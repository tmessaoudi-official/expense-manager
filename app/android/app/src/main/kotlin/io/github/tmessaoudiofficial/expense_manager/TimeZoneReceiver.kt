package io.github.tmessaoudiofficial.expense_manager

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.work.Data
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequest
import androidx.work.WorkManager
import dev.fluttercommunity.workmanager.BackgroundWorker
import dev.fluttercommunity.workmanager.UNIQUE_NAME_KEY

/** Reminders wait for an hour of the wall: in another time zone they are set again (docs/spec/06-architecture.md §6.5). */
class TimeZoneReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_TIMEZONE_CHANGED) return
        val data = Data.Builder()
            .putString(BackgroundWorker.DART_TASK_KEY, TASK)
            .putString(UNIQUE_NAME_KEY, TASK)
            .build()
        val work = OneTimeWorkRequest.Builder(BackgroundWorker::class.java).setInputData(data).build()
        WorkManager.getInstance(context).enqueueUniqueWork(TASK, ExistingWorkPolicy.REPLACE, work)
    }

    private companion object {
        /** `app/lib/start/daily.dart` knows it by the same name. */
        const val TASK = "io.github.tmessaoudiofficial.expenseManager.reminders"
    }
}
