package com.gintekno.petakrintis;

import android.app.Activity;
import android.util.Log;
import android.widget.Toast;

import com.google.android.play.core.appupdate.AppUpdateManager;
import com.google.android.play.core.appupdate.AppUpdateManagerFactory;
import com.google.android.play.core.appupdate.AppUpdateOptions;
import com.google.android.play.core.install.InstallStateUpdatedListener;
import com.google.android.play.core.install.model.AppUpdateType;
import com.google.android.play.core.install.model.InstallStatus;
import com.google.android.play.core.install.model.UpdateAvailability;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;
import java.util.Collections;
import java.util.Set;

/** Pembaruan flexible dari Play Store. Tidak berbuat apa-apa bila game dipasang dari APK. */
public final class PetakUpdate extends GodotPlugin {
    private static final SignalInfo READY = new SignalInfo("update_ready");
    private AppUpdateManager manager;
    private boolean checked;
    private volatile boolean downloaded;
    private final InstallStateUpdatedListener listener = state -> {
        if (state.installStatus() == InstallStatus.DOWNLOADED) ready();
    };

    public PetakUpdate(Godot godot) { super(godot); }

    @Override public String getPluginName() { return "PetakUpdate"; }
    @Override public Set<SignalInfo> getPluginSignals() { return Collections.singleton(READY); }

    @UsedByGodot public boolean isReady() { return downloaded; }

    /** Menawarkan pembaruan paling banyak sekali tiap game dibuka. */
    @UsedByGodot public void check() {
        runOnUiThread(() -> {
            Activity activity = getActivity();
            if (activity == null || checked) return;
            checked = true;
            if (manager == null) {
                manager = AppUpdateManagerFactory.create(activity);
                manager.registerListener(listener);
            }
            manager.getAppUpdateInfo().addOnSuccessListener(info -> {
                int status = info.installStatus();
                if (status == InstallStatus.DOWNLOADED) {
                    ready();
                } else if (status != InstallStatus.PENDING && status != InstallStatus.DOWNLOADING
                        && info.updateAvailability() == UpdateAvailability.UPDATE_AVAILABLE
                        && info.isUpdateTypeAllowed(AppUpdateType.FLEXIBLE)
                        && !activity.isFinishing()) {
                    manager.startUpdateFlow(info, activity, AppUpdateOptions.defaultOptions(AppUpdateType.FLEXIBLE));
                }
            }).addOnFailureListener(error -> {
                checked = false;
                Log.i("PetakUpdate", "Pembaruan tidak bisa diperiksa: " + error.getMessage());
            });
        });
    }

    /** Memasang yang sudah terunduh, lalu Play memulai ulang game. */
    @UsedByGodot public void install() {
        runOnUiThread(() -> {
            if (manager == null) return;
            manager.completeUpdate().addOnFailureListener(error -> {
                Activity activity = getActivity();
                if (activity != null) Toast.makeText(activity, "Pembaruan gagal dipasang. Coba lagi.", Toast.LENGTH_LONG).show();
            });
        });
    }

    private void ready() {
        downloaded = true;
        emitSignal(READY);
    }

    @Override public void onMainDestroy() {
        if (manager != null) manager.unregisterListener(listener);
    }
}
