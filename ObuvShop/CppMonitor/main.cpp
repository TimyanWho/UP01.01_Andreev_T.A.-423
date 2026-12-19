#define NOMINMAX
#include <windows.h>
#include <tlhelp32.h>
#include <psapi.h>
#include <conio.h>

#include <algorithm>
#include <chrono>
#include <cstdlib>
#include <cwchar>
#include <ctime>
#include <filesystem>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <sstream>
#include <string>
#include <thread>

#pragma comment(lib, "Psapi.lib")

namespace fs = std::filesystem;

// Монитор отслеживает основной исполняемый файл нашего WPF-приложения.
const std::wstring TARGET_PROCESS = L"ObuvShop.exe";
const DWORD REFRESH_INTERVAL_MS = 1000;

struct ProcessSnapshot
{
    DWORD processId = 0;
    ULONGLONG cpuTime100ns = 0;
    ULONGLONG creationTime100ns = 0;
    double memoryMb = 0.0;
    double uptimeSeconds = 0.0;
    bool metricsAvailable = false;
};

ULONGLONG FileTimeToUInt64(const FILETIME& value)
{
    ULARGE_INTEGER result{};
    result.LowPart = value.dwLowDateTime;
    result.HighPart = value.dwHighDateTime;
    return result.QuadPart;
}

std::string GetTimestamp()
{
    const std::time_t now = std::time(nullptr);
    std::tm localTime{};
    localtime_s(&localTime, &now);

    std::ostringstream stream;
    stream << std::put_time(&localTime, "%Y-%m-%d %H:%M:%S");
    return stream.str();
}

std::string FormatDuration(double totalSeconds)
{
    const auto seconds = static_cast<unsigned long long>(std::max(0.0, totalSeconds));
    const auto hours = seconds / 3600;
    const auto minutes = (seconds % 3600) / 60;
    const auto remainingSeconds = seconds % 60;

    std::ostringstream stream;
    stream << std::setfill('0') << std::setw(2) << hours << ":"
           << std::setw(2) << minutes << ":"
           << std::setw(2) << remainingSeconds;
    return stream.str();
}

fs::path GetLogPath()
{
    wchar_t* localAppData = nullptr;
    size_t length = 0;
    std::wstring root;

    if (_wdupenv_s(&localAppData, &length, L"LOCALAPPDATA") == 0 && localAppData != nullptr)
    {
        root = localAppData;
        free(localAppData);
    }
    else
    {
        root = L".";
    }

    const fs::path directory = fs::path(root) / L"ObuvShopActivityMonitor";
    fs::create_directories(directory);
    return directory / L"activity_log.csv";
}

void WriteLog(const fs::path& logPath,
              const std::string& eventName,
              const ProcessSnapshot* process,
              double cpuPercent = 0.0)
{
    const bool needsHeader = !fs::exists(logPath) || fs::file_size(logPath) == 0;
    std::ofstream file(logPath, std::ios::out | std::ios::app);
    if (!file.is_open())
    {
        return;
    }

    if (needsHeader)
    {
        file << "timestamp,event,process_name,pid,cpu_percent,memory_mb,uptime\n";
    }

    file << GetTimestamp() << ','
         << eventName << ','
         << "ObuvShop.exe" << ',';

    if (process != nullptr)
    {
        file << process->processId << ','
             << std::fixed << std::setprecision(2) << cpuPercent << ','
             << process->memoryMb << ','
             << FormatDuration(process->uptimeSeconds);
    }
    else
    {
        file << ",,,";
    }

    file << '\n';
}

bool FindTargetProcess(ProcessSnapshot& result)
{
    HANDLE snapshot = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    if (snapshot == INVALID_HANDLE_VALUE)
    {
        return false;
    }

    PROCESSENTRY32W entry{};
    entry.dwSize = sizeof(entry);

    bool found = false;
    if (Process32FirstW(snapshot, &entry))
    {
        do
        {
            if (_wcsicmp(entry.szExeFile, TARGET_PROCESS.c_str()) == 0)
            {
                result.processId = entry.th32ProcessID;
                found = true;
                break;
            }
        } while (Process32NextW(snapshot, &entry));
    }

    CloseHandle(snapshot);
    if (!found)
    {
        return false;
    }

    HANDLE processHandle = OpenProcess(PROCESS_QUERY_INFORMATION | PROCESS_VM_READ,
                                       FALSE,
                                       result.processId);
    if (processHandle == nullptr)
    {
        processHandle = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION,
                                    FALSE,
                                    result.processId);
    }

    if (processHandle == nullptr)
    {
        return true; // Процесс найден, но Windows не разрешила прочитать его показатели.
    }

    FILETIME creationTime{}, exitTime{}, kernelTime{}, userTime{};
    if (GetProcessTimes(processHandle, &creationTime, &exitTime, &kernelTime, &userTime))
    {
        result.creationTime100ns = FileTimeToUInt64(creationTime);
        result.cpuTime100ns = FileTimeToUInt64(kernelTime) + FileTimeToUInt64(userTime);

        FILETIME currentTime{};
        GetSystemTimeAsFileTime(&currentTime);
        const ULONGLONG now = FileTimeToUInt64(currentTime);
        if (now >= result.creationTime100ns)
        {
            result.uptimeSeconds = static_cast<double>(now - result.creationTime100ns) / 10000000.0;
        }

        PROCESS_MEMORY_COUNTERS_EX memoryCounters{};
        memoryCounters.cb = sizeof(memoryCounters);
        if (GetProcessMemoryInfo(processHandle,
                                 reinterpret_cast<PROCESS_MEMORY_COUNTERS*>(&memoryCounters),
                                 sizeof(memoryCounters)))
        {
            result.memoryMb = static_cast<double>(memoryCounters.WorkingSetSize) / (1024.0 * 1024.0);
        }

        result.metricsAvailable = true;
    }

    CloseHandle(processHandle);
    return true;
}

double CalculateCpuPercent(const ProcessSnapshot& current,
                           ULONGLONG previousCpuTime,
                           ULONGLONG elapsedMilliseconds,
                           DWORD processorCount)
{
    if (!current.metricsAvailable || previousCpuTime == 0 || elapsedMilliseconds == 0 ||
        current.cpuTime100ns < previousCpuTime)
    {
        return 0.0;
    }

    const double cpuMilliseconds =
        static_cast<double>(current.cpuTime100ns - previousCpuTime) / 10000.0;
    const double elapsed = static_cast<double>(elapsedMilliseconds);
    const double cores = static_cast<double>(std::max<DWORD>(1, processorCount));

    // Значение нормировано на число логических процессоров: 100% означает полную загрузку CPU.
    return std::clamp((cpuMilliseconds / (elapsed * cores)) * 100.0, 0.0, 100.0);
}

void PrintDashboard(const fs::path& logPath,
                    bool isRunning,
                    const ProcessSnapshot* process,
                    double cpuPercent)
{
    HANDLE output = GetStdHandle(STD_OUTPUT_HANDLE);
    COORD topLeft{ 0, 0 };
    SetConsoleCursorPosition(output, topLeft);

    std::cout << "============================================================\n";
    std::cout << "          МОНИТОР АКТИВНОСТИ: ООО «Обувь»\n";
    std::cout << "============================================================\n\n";
    std::cout << u8"Отслеживаемое приложение: ObuvShop.exe\n";

    if (isRunning && process != nullptr)
    {
        std::cout << u8"Состояние: РАБОТАЕТ\n";
        std::cout << "PID: " << process->processId << "\n";
        if (process->metricsAvailable)
        {
            std::cout << std::fixed << std::setprecision(2)
                      << u8"ЦП: " << cpuPercent << "%\n";
            std::cout << u8"Память (Working Set): " << process->memoryMb << " MB\n";
            std::cout << u8"Время работы: " << FormatDuration(process->uptimeSeconds) << "\n";
        }
        else
        {
            std::cout << u8"Показатели недоступны: Windows ограничила доступ\n";
        }
    }
    else
    {
        std::cout << u8"Состояние: ОЖИДАНИЕ - запустите ObuvShop\n";
        std::cout << u8"PID: -\nЦП: -\nПамять: -\nВремя работы: -\n";
    }

    std::cout << u8"\nЖурнал CSV: " << logPath.u8string() << "\n";
    std::cout << u8"Нажмите Q, чтобы остановить монитор.\n";
    std::cout.flush();
}

int main()
{
    SetConsoleOutputCP(CP_UTF8);
    SetConsoleCP(CP_UTF8);
    SetConsoleTitleW(L"ObuvShop - мониторинг активности");
    system("cls");

    HANDLE singleInstance = CreateMutexW(nullptr, TRUE, L"Local\\ObuvShopActivityMonitorMutex");
    if (singleInstance != nullptr && GetLastError() == ERROR_ALREADY_EXISTS)
    {
        std::cout << u8"Монитор уже запущен.\n";
        CloseHandle(singleInstance);
        std::cout << u8"Нажмите любую клавишу для закрытия...";
        _getch();
        return 0;
    }

    fs::path logPath;
    try
    {
        logPath = GetLogPath();
    }
    catch (const std::exception&)
    {
        logPath = L"activity_log.csv";
    }

    SYSTEM_INFO systemInfo{};
    GetSystemInfo(&systemInfo);
    const DWORD processorCount = std::max<DWORD>(1, systemInfo.dwNumberOfProcessors);

    bool wasRunning = false;
    DWORD previousPid = 0;
    ULONGLONG previousCpuTime = 0;
    ULONGLONG previousTick = GetTickCount64();
    ProcessSnapshot lastProcess{};

    std::cout << u8"Монитор запущен. Ожидание ObuvShop.exe...\n";
    std::this_thread::sleep_for(std::chrono::milliseconds(600));

    bool keepRunning = true;
    while (keepRunning)
    {
        if (_kbhit())
        {
            const int key = _getch();
            if (key == 'q' || key == 'Q')
            {
                keepRunning = false;
                break;
            }
        }

        ProcessSnapshot current{};
        const bool found = FindTargetProcess(current);
        double cpuPercent = 0.0;
        const ULONGLONG currentTick = GetTickCount64();
        const ULONGLONG elapsed = currentTick > previousTick ? currentTick - previousTick : 0;

        if (found)
        {
            if (!wasRunning || current.processId != previousPid)
            {
                WriteLog(logPath, "STARTED", &current, 0.0);
                previousCpuTime = 0;
            }
            else if (current.metricsAvailable)
            {
                cpuPercent = CalculateCpuPercent(current, previousCpuTime, elapsed, processorCount);
            }

            WriteLog(logPath, "SAMPLE", &current, cpuPercent);
            PrintDashboard(logPath, true, &current, cpuPercent);

            wasRunning = true;
            previousPid = current.processId;
            previousCpuTime = current.metricsAvailable ? current.cpuTime100ns : 0;
            lastProcess = current;
        }
        else
        {
            if (wasRunning)
            {
                WriteLog(logPath, "STOPPED", &lastProcess, 0.0);
            }

            PrintDashboard(logPath, false, nullptr, 0.0);
            wasRunning = false;
            previousPid = 0;
            previousCpuTime = 0;
        }

        previousTick = currentTick;

        for (DWORD waited = 0; waited < REFRESH_INTERVAL_MS && keepRunning; waited += 100)
        {
            if (_kbhit())
            {
                const int key = _getch();
                if (key == 'q' || key == 'Q')
                {
                    keepRunning = false;
                    break;
                }
            }
            std::this_thread::sleep_for(std::chrono::milliseconds(100));
        }
    }

    if (wasRunning)
    {
        WriteLog(logPath, "MONITOR_STOPPED", &lastProcess, 0.0);
    }

    if (singleInstance != nullptr)
    {
        ReleaseMutex(singleInstance);
        CloseHandle(singleInstance);
    }

    std::cout << u8"\nМонитор остановлен. Журнал сохранён: " << logPath.u8string() << "\n";
    return 0;
}
