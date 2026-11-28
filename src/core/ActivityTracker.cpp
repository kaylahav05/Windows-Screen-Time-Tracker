
#include "ActivityTracker.h"
#include "../database/DatabaseManager.h"
#include <qfileinfo.h>

// recieve new window notifications
void CALLBACK ActivityTracker::WinEventProc(
	HWINEVENTHOOK hook,
	DWORD event,
	HWND hwnd,
	LONG idObject,
	LONG idChild,
	DWORD idEventThread,
	DWORD dwmsEventTime
) {
	if (event == EVENT_SYSTEM_FOREGROUND &&
		idObject == OBJID_WINDOW &&
		idChild == CHILDID_SELF &&
		hwnd != nullptr &&
		activeTracker != nullptr)
	{
		activeTracker->HandleWindowChange(hwnd);
	}
}

ActivityTracker::ActivityTracker(DatabaseManager& db) : database(db) {}


// start up the tracking system
void ActivityTracker::InitializeActivityTracker() {
	activeTracker = this;

	event_hook = SetWinEventHook( // creates the hook to start detecting window changes
		EVENT_SYSTEM_FOREGROUND,
		EVENT_SYSTEM_FOREGROUND,
		nullptr,
		WinEventProc,
		0,
		0,
		WINEVENT_OUTOFCONTEXT
	);

	if (event_hook == nullptr) {
		DWORD error = GetLastError();
		// handle error
	}

	// get initial window
	HWND hwnd = GetForegroundWindow();
	if (hwnd != nullptr) {
		HandleWindowChange(hwnd);
	}

}

// start the tracking of the current window
void ActivityTracker::StartTracking(HWND hWnd) {
		
	is_tracking = true;

	// reset the previous session's data
	current_session = activity_session{};
	current_session.application_name = "Unknown";

	// record the start time
	current_session.start_time = QDateTime::currentDateTimeUtc();
	start_tick = GetTickCount64();

	// get window title
	int max_count = 256;
	wchar_t lpwstr_window_title[256];
	int length = GetWindowTextW(hWnd, lpwstr_window_title, max_count);
	QString window_title;

	if (length > 0) {
		window_title = QString::fromWCharArray(lpwstr_window_title);
	}
	else {
		window_title = "No title found";
	}
	current_session.window_title = window_title;

	// get application title
	DWORD process_id = 0;
	GetWindowThreadProcessId(hWnd, &process_id);
	current_session.process_id = process_id;

	HANDLE process = OpenProcess(
		PROCESS_QUERY_LIMITED_INFORMATION,
		FALSE,
		process_id
	);


	if (process) {
		WCHAR name_buffer[MAX_PATH];
		DWORD size = MAX_PATH;

		if (QueryFullProcessImageNameW(process, 0, name_buffer, &size)) {

			current_session.executable_path =
				QString::fromWCharArray(name_buffer, size);

			current_session.application_name =
				QFileInfo(current_session.executable_path).fileName();
		}
		else {
			current_session.process_error = GetLastError();
			
		}
		CloseHandle(process);
	}
	else {
		current_session.process_error = GetLastError();
	}

	WCHAR class_name[256] = {};
	if (GetClassNameW(hWnd, class_name, 256) > 0) {
		current_session.window_class =
			QString::fromWCharArray(class_name);
	}
}

// end the tracking of the current window, send info away
void ActivityTracker::EndTracking() {

	// eventually need this function to be called during shutdown.
	if (!is_tracking) {
		return;
	}
	is_tracking = false;

	// record the end time
	current_session.end_time = QDateTime::currentDateTimeUtc();
	end_tick = GetTickCount64();

	// measure duration
	ULONGLONG tick_duration = end_tick - start_tick;
	current_session.duration_ms = static_cast<qint64>(tick_duration);

	// basic category for now
	QString category = "Uncategorized";
	current_session.category = category;

	// send info to the database manager
	qint64 id = database.AddSession(current_session);
	if (id == -1) {
		qWarning() << "Failed to save activity session";
	}

}

// handles window change by ending current tracking and starting new
void ActivityTracker::HandleWindowChange(HWND hwnd) {
	if (hwnd == current_hwnd) {
		return;
	}

	if (is_tracking) {
		EndTracking();
	}

	current_hwnd = hwnd;
	StartTracking(hwnd);
}

// quit and clean
void ActivityTracker::QuitActivityTracker(){
	if (event_hook != nullptr) {
		UnhookWinEvent(event_hook);
		event_hook = nullptr;
	}
	activeTracker = nullptr;

	if (is_tracking) {
		EndTracking();
	}
}

