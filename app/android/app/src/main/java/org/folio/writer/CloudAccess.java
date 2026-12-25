package org.folio.writer;

import android.app.Activity;
import android.content.Intent;
import android.content.SharedPreferences;
import android.net.Uri;
import android.security.keystore.KeyGenParameterSpec;
import android.security.keystore.KeyProperties;
import android.util.Base64;
import com.google.android.gms.auth.api.identity.AuthorizationRequest;
import com.google.android.gms.auth.api.identity.AuthorizationResult;
import com.google.android.gms.auth.api.identity.Identity;
import com.google.android.gms.common.api.Scope;
import io.flutter.plugin.common.MethodChannel.Result;
import java.nio.charset.StandardCharsets;
import java.security.KeyStore;
import java.util.Collections;
import javax.crypto.Cipher;
import javax.crypto.KeyGenerator;
import javax.crypto.SecretKey;
import javax.crypto.spec.GCMParameterSpec;

final class CloudAccess {
    static final int GOOGLE_REQUEST = 61;
    private static final String KEY = "org.folio.writer.refresh";
    private final Activity activity;
    private Result pending;

    CloudAccess(Activity activity) { this.activity = activity; }

    void browser(String url, Result reply) {
        try {
            Uri uri=Uri.parse(url);
            if(!"https".equals(uri.getScheme()))throw new IllegalArgumentException();
            activity.startActivity(new Intent(Intent.ACTION_VIEW,uri));
            reply.success(null);
        }catch(Exception e){reply.error("browser","Browser unavailable",null);}
    }

    void authorize(Result reply, boolean silent) {
        if(pending!=null){reply.error("busy","Authorization pending",null);return;}
        pending=reply;
        try {
            Scope scope=new Scope("https://www.googleapis.com/auth/drive.appdata");
            AuthorizationRequest request=AuthorizationRequest.builder()
                .setRequestedScopes(Collections.singletonList(scope)).build();
            Identity.getAuthorizationClient(activity).authorize(request)
                .addOnSuccessListener(result->{
                    try {
                        if(result.hasResolution()){
                            if(silent){complete(null);return;}
                            activity.startIntentSenderForResult(result.getPendingIntent().getIntentSender(),
                                GOOGLE_REQUEST,null,0,0,0);
                        }else complete(result.getAccessToken());
                    }catch(Exception error){complete(null);}
                }).addOnFailureListener(error->complete(null));
        }catch(Exception error){complete(null);}
    }

    void returned(Intent data){
        try{
            AuthorizationResult result=Identity.getAuthorizationClient(activity)
                .getAuthorizationResultFromIntent(data);
            complete(result.getAccessToken());
        }catch(Exception error){complete(null);}
    }

    private void complete(String token){
        Result reply=pending;
        pending=null;
        if(reply==null)return;
        if(token==null)reply.error("google","Authorization unavailable",null);
        else reply.success(token);
    }

    // Called only on the storage worker. Keep the AES key non-exportable.
    String secret(String operation,String service,String text)throws Exception{
        SharedPreferences prefs=activity.getSharedPreferences("cloud",Activity.MODE_PRIVATE);
        if(operation.equals("remove")){
            if(!prefs.edit().remove(service).commit())throw new java.io.IOException();
            return null;
        }
        String stored=prefs.getString(service,null);
        boolean read=operation.equals("read");
        if(read && stored==null)return null;
        KeyStore store=KeyStore.getInstance("AndroidKeyStore");
        store.load(null);
        if(!store.containsAlias(KEY)){
            KeyGenerator gen=KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES,"AndroidKeyStore");
            gen.init(new KeyGenParameterSpec.Builder(KEY,KeyProperties.PURPOSE_ENCRYPT|KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE).build());
            gen.generateKey();
        }
        SecretKey key=(SecretKey)store.getKey(KEY,null);
        Cipher cipher=Cipher.getInstance("AES/GCM/NoPadding");
        if(read){
            String[] parts=stored.split(":",2);
            cipher.init(Cipher.DECRYPT_MODE,key,new GCMParameterSpec(128,Base64.decode(parts[0],Base64.NO_WRAP)));
            cipher.updateAAD(service.getBytes(StandardCharsets.UTF_8));
            return new String(cipher.doFinal(Base64.decode(parts[1],Base64.NO_WRAP)),StandardCharsets.UTF_8);
        }
        cipher.init(Cipher.ENCRYPT_MODE,key);
        cipher.updateAAD(service.getBytes(StandardCharsets.UTF_8));
        String value=Base64.encodeToString(cipher.getIV(),Base64.NO_WRAP)+":"+
            Base64.encodeToString(cipher.doFinal(text.getBytes(StandardCharsets.UTF_8)),Base64.NO_WRAP);
        if(!prefs.edit().putString(service,value).commit())throw new java.io.IOException();
        return null;
    }
}
