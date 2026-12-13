package com.sakhi.app.sakhi

import android.app.Activity
import android.app.AlertDialog
import android.os.Bundle

/** Available from Health Connect even before onboarding or while Sakhi is locked. */
class HealthPermissionsRationaleActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        AlertDialog.Builder(this, android.R.style.Theme_DeviceDefault_Dialog_Alert)
            .setTitle(R.string.health_permissions_title)
            .setMessage(R.string.health_permissions_rationale)
            .setPositiveButton(android.R.string.ok) { _, _ -> finish() }
            .setOnCancelListener { finish() }
            .show()
    }
}
