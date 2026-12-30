package com.gintekno.petakrintis;

import android.app.Activity;
import android.os.CancellationSignal;
import android.widget.Toast;

import androidx.core.content.ContextCompat;
import androidx.credentials.ClearCredentialStateRequest;
import androidx.credentials.Credential;
import androidx.credentials.CredentialManager;
import androidx.credentials.CredentialManagerCallback;
import androidx.credentials.GetCredentialRequest;
import androidx.credentials.GetCredentialResponse;
import androidx.credentials.exceptions.ClearCredentialException;
import androidx.credentials.exceptions.GetCredentialCancellationException;
import androidx.credentials.exceptions.GetCredentialException;

import com.google.android.libraries.identity.googleid.GetSignInWithGoogleOption;
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential;
import com.google.firebase.auth.FirebaseAuth;
import com.google.firebase.auth.FirebaseUser;
import com.google.firebase.auth.GoogleAuthProvider;
import com.godot.game.app.R;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;
import java.util.Set;

public final class PetakAuth extends GodotPlugin {
    private static final SignalInfo LOGIN = new SignalInfo("login_success", String.class, String.class);
    private static final SignalInfo TOKEN = new SignalInfo("token_ready", String.class);
    private final FirebaseAuth auth = FirebaseAuth.getInstance();
    private CancellationSignal pending;

    public PetakAuth(Godot godot) { super(godot); }

    @Override public String getPluginName() { return "PetakAuth"; }
    @Override public Set<SignalInfo> getPluginSignals() { return new java.util.HashSet<>(java.util.Arrays.asList(LOGIN, TOKEN)); }

    @UsedByGodot public String uid() {
        FirebaseUser user = auth.getCurrentUser();
        return user == null ? "" : user.getUid();
    }

    @UsedByGodot public void login() {
        runOnUiThread(() -> {
            Activity activity = getActivity();
            if (activity == null || pending != null) return;
            pending = new CancellationSignal();
            var google = new GetSignInWithGoogleOption.Builder(activity.getString(R.string.default_web_client_id)).build();
            var request = new GetCredentialRequest.Builder().addCredentialOption(google).build();
            CredentialManager.create(activity).getCredentialAsync(activity, request, pending,
                ContextCompat.getMainExecutor(activity), new CredentialManagerCallback<GetCredentialResponse, GetCredentialException>() {
                    @Override public void onResult(GetCredentialResponse response) {
                        Credential credential = response.getCredential();
                        if (!GoogleIdTokenCredential.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL.equals(credential.getType())) {
                            failed();
                            return;
                        }
                        try {
                            String idToken = GoogleIdTokenCredential.createFrom(credential.getData()).getIdToken();
                            auth.signInWithCredential(GoogleAuthProvider.getCredential(idToken, null))
                                .addOnCompleteListener(task -> {
                                    pending = null;
                                    if (!task.isSuccessful()) {
                                        failed();
                                        return;
                                    }
                                    FirebaseUser user = task.getResult().getUser();
                                    String name = user.getDisplayName();
                                    emitSignal(LOGIN, user.getUid(), name == null ? "Pemain" : name);
                                });
                        } catch (Exception malformed) {
                            failed();
                        }
                    }

                    @Override public void onError(GetCredentialException error) {
                        pending = null;
                        if (!(error instanceof GetCredentialCancellationException)) failed();
                    }
                });
        });
    }

    private void failed() {
        pending = null;
        Activity activity = getActivity();
        if (activity != null) Toast.makeText(activity, "Login Google gagal. Periksa akun dan internet, lalu coba lagi.", Toast.LENGTH_LONG).show();
    }

    @UsedByGodot public void requestToken() {
        runOnUiThread(() -> {
            FirebaseUser user = auth.getCurrentUser();
            if (user == null) {
                emitSignal(TOKEN, "");
                return;
            }
            user.getIdToken(false).addOnCompleteListener(task -> {
                String token = task.isSuccessful() && user.getUid().equals(uid()) ? task.getResult().getToken() : null;
                emitSignal(TOKEN, token == null ? "" : token);
            });
        });
    }

    @UsedByGodot public void logout() {
        auth.signOut();
        runOnUiThread(() -> {
            Activity activity = getActivity();
            if (activity == null) return;
            CredentialManager.create(activity).clearCredentialStateAsync(new ClearCredentialStateRequest(),
                null, ContextCompat.getMainExecutor(activity), new CredentialManagerCallback<Void, ClearCredentialException>() {
                    @Override public void onResult(Void result) {}
                    @Override public void onError(ClearCredentialException error) {
                        // Firebase sudah keluar. Pemilih akun Google dapat dibuka lagi.
                    }
                });
        });
    }

    @Override public void onMainDestroy() {
        if (pending != null) pending.cancel();
    }
}
