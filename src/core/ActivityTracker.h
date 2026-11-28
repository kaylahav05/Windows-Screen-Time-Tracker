
#pragma once

#include <Windows.h>
#include <QString>
#include <QDateTime>
#include <QtTypes>
#include "../database/DatabaseManager.h"
#include "ActivitySession.h"

class ActivityTracker
{
public:
    explicit ActivityTracker(DatabaseManager& db);
    void InitializeActivityTracker();
    void StartTracking(HWND hwnd);
    void EndTracking();
    void HandleWindowChange(HWND hwnd);
    void QuitActivityTracker();

private:
    DatabaseManager& database;
    activity_session current_session;
    HWND current_hwnd = nullptr;

    bool is_tracking = false;
    ULONGLONG start_tick = 0;
    ULONGLONG end_tick = 0;

    wchar_t lpwstr_window_title[256]{};
    int max_count = 256;

    inline static ActivityTracker* activeTracker = nullptr;
    HWINEVENTHOOK event_hook = nullptr;

    static void CALLBACK WinEventProc(
        HWINEVENTHOOK hook,
        DWORD event,
        HWND hwnd,
        LONG idObject,
        LONG idChild,
        DWORD idEventThread,
        DWORD dwmsEventTime
    );
};


