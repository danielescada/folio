package org.folio.writer;

import android.bluetooth.*;
import android.content.*;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.*;
import android.provider.OpenableColumns;
import android.util.AtomicFile;
import java.io.*;
import java.util.*;
import java.util.concurrent.*;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.MethodChannel.Result;

// Android API adapter only. Dart owns the library, wire protocol and merge.
public final class MainActivity extends FlutterActivity {
    private static final String CONNECT = "android.permission.BLUETOOTH_CONNECT";
    private final ExecutorService worker = Executors.newSingleThreadExecutor();
    private final Handler main = new Handler(Looper.getMainLooper());
    private Result awaiting;
    private final CloudAccess cloud = new CloudAccess(this);
    private byte[] exportBytes;
    private int importLimit;
    private volatile BluetoothSocket socket;
    private volatile BluetoothServerSocket listener;
    private volatile boolean stopWaiting;
    private final Runnable timeout = this::disconnect;
    private static final class DocumentTooLarge extends IOException {}

    @Override public void configureFlutterEngine(FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        new MethodChannel(engine.getDartExecutor().getBinaryMessenger(),"org.folio.writer/storage")
            .setMethodCallHandler(this::handle);
    }

    private void handle(MethodCall call, Result reply) {
        // accept() occupies the worker. Closing its server socket on this
        // thread releases it immediately without touching an active transfer.
        if(call.method.equals("cancelAccept")){
            cancelAccept();
            reply.success(null);
            return;
        }
        if(call.method.equals("accept"))stopWaiting=false;
        if(call.method.equals("browser")){cloud.browser((String)call.arguments,reply);return;}
        if(call.method.equals("googleDrive")){cloud.authorize(reply, Boolean.TRUE.equals(call.arguments));return;}
        if(call.method.equals("cloudSecret")){
            submit(reply,()->cloud.secret(call.argument("op"),call.argument("service"),call.argument("text")));
            return;
        }
        boolean permission=call.method.equals("paired") && Build.VERSION.SDK_INT>=31 &&
            checkSelfPermission(CONNECT)!=PackageManager.PERMISSION_GRANTED;
        if(!call.method.equals("open")&&!call.method.equals("export")&&!permission){
            submit(reply,()->platform(call));
            return;
        }
        if(awaiting!=null){reply.error("busy","Aguarde / Please wait",null);return;}
        awaiting=reply;
        try {
            if(permission){
                requestPermissions(new String[]{CONNECT},3);
            }else if(call.method.equals("open")){
                importLimit=(int)call.arguments;
                startActivityForResult(new Intent(Intent.ACTION_OPEN_DOCUMENT)
                    .addCategory(Intent.CATEGORY_OPENABLE).setType("*/*"),1);
            }else{
                exportBytes=call.argument("bytes");
                String name=call.argument("name");
                String mime=call.argument("mime");
                startActivityForResult(new Intent(Intent.ACTION_CREATE_DOCUMENT)
                    .addCategory(Intent.CATEGORY_OPENABLE).setType(mime==null?"text/markdown":mime)
                    .putExtra(Intent.EXTRA_TITLE,name.replace('/','-')),2);
            }
        }catch(Exception e){awaiting=null;exportBytes=null;reply.error(call.method,e.toString(),null);}
    }

    private void submit(Result result,Callable<Object> task){
        worker.execute(()->{
            try{
                Object value=task.call();
                main.post(()->result.success(value));
            }catch(DocumentTooLarge e){
                main.post(()->result.error("size","16 MiB",null));
            }catch(java.net.SocketTimeoutException e){
                main.post(()->result.error("timeout","Bluetooth timeout",null));
            }catch(Exception e){
                main.post(()->result.error("platform",e.toString(),null));
            }
        });
    }

    @Override public void onRequestPermissionsResult(int code,String[] names,int[] grants){
        super.onRequestPermissionsResult(code,names,grants);
        if(code==3 && awaiting!=null){
            Result reply=awaiting;
            awaiting=null;
            if(grants.length==0 || grants[0]!=PackageManager.PERMISSION_GRANTED){
                reply.error("permission","Nearby devices",null);
            }else submit(reply,this::paired);
        }
    }

    @Override protected void onActivityResult(int request,int result,Intent data){
        super.onActivityResult(request,result,data);
        if(request==CloudAccess.GOOGLE_REQUEST){cloud.returned(data);return;}
        if((request!=1&&request!=2)||awaiting==null)return;
        Uri uri=result==RESULT_OK && data!=null ? data.getData():null;
        Result reply=awaiting;
        awaiting=null;
        byte[] content=exportBytes;
        int limit=importLimit;
        exportBytes=null;
        if(uri==null||!"content".equals(uri.getScheme())){reply.success(null);return;}
        submit(reply,()->{
            if(request==2){
                try(OutputStream out=getContentResolver().openOutputStream(uri,"wt")){
                    if(out==null)throw new IOException("Cannot open output");
                    out.write(content);
                }
                return true;
            }
            String name="Fólio.md";
            try(android.database.Cursor cursor=getContentResolver().query(uri,
                    new String[]{OpenableColumns.DISPLAY_NAME},null,null,null)){
                if(cursor!=null&&cursor.moveToFirst())name=cursor.getString(0);
            }
            ByteArrayOutputStream buffer=new ByteArrayOutputStream();
            try(InputStream in=getContentResolver().openInputStream(uri)){
                if(in==null)throw new IOException("Cannot open document");
                byte[] bytes=new byte[8192];
                int n;
                while((n=in.read(bytes))!=-1){
                    if(buffer.size()+n>limit)throw new DocumentTooLarge();
                    buffer.write(bytes,0,n);
                }
            }
            Map<String,Object> doc=new HashMap<>();
            doc.put("name",name);
            doc.put("bytes",buffer.toByteArray());
            return doc;
        });
    }

    private Object platform(MethodCall call) throws Exception {
        switch(call.method){
            case "home":
                // Recover an interrupted AtomicFile write from releases <= 0.4.
                File old=new File(getFilesDir(),"library.json");
                if(new File(old.getPath()+".bak").exists()){
                    new AtomicFile(old).openRead().close();
                }
                Map<String,Object> info=new HashMap<>();
                info.put("path",getFilesDir().getAbsolutePath());
                info.put("preferences",getSharedPreferences("preferences",MODE_PRIVATE).getAll());
                return info;
            case "paired":return paired();
            case "accept":
                accept(call.argument("address"),call.argument("uuid"));
                return null;
            case "read":
                int length=(int)call.arguments;
                if(length<=0||length>65536)throw new IOException("Buffer size");
                byte[] bytes=new byte[length];
                int count=activeSocket().getInputStream().read(bytes);
                if(count<0)throw new EOFException();
                return count==length?bytes:Arrays.copyOf(bytes,count);
            case "write":
                OutputStream out=activeSocket().getOutputStream();
                out.write((byte[])call.arguments);
                out.flush();
                return null;
            case "close":disconnect();return null;
            default:throw new IllegalArgumentException(call.method);
        }
    }

    private BluetoothAdapter adapter() throws IOException {
        if(Build.VERSION.SDK_INT>=31 && checkSelfPermission(CONNECT)!=PackageManager.PERMISSION_GRANTED)
            throw new IOException("Autorize dispositivos próximos / Allow Nearby devices");
        BluetoothManager manager=getSystemService(BluetoothManager.class);
        BluetoothAdapter bt=manager==null?null:manager.getAdapter();
        if(bt==null||!bt.isEnabled())throw new IOException("Ative o Bluetooth / Enable Bluetooth");
        return bt;
    }

    private Map<String,String> paired() throws IOException {
        Map<String,String> result=new HashMap<>();
        for(BluetoothDevice device:adapter().getBondedDevices()){
            String name=device.getName();
            result.put(device.getAddress(),name==null?"Bluetooth":name);
        }
        return result;
    }

    private void accept(String address,String uuid) throws IOException {
        disconnect();
        BluetoothAdapter bt=adapter();
        BluetoothDevice device=bt.getRemoteDevice(address);
        if(!bt.getBondedDevices().contains(device))throw new IOException("Pairing");
        try(BluetoothServerSocket server=bt.listenUsingRfcommWithServiceRecord("Folio",UUID.fromString(uuid))){
            listener=server;
            if(stopWaiting || isDestroyed())throw new IOException("Cancelled");
            BluetoothSocket peer=server.accept(60000);
            if(stopWaiting || !device.equals(peer.getRemoteDevice())||isDestroyed()){
                peer.close();
                throw new IOException("Bluetooth device");
            }
            socket=peer;
            main.postDelayed(timeout,90000);
        }finally{
            listener=null;
        }
    }

    private void cancelAccept(){
        stopWaiting=true;
        BluetoothServerSocket server=listener;
        if(server!=null)try{server.close();}catch(IOException ignored){}
    }

    // Only time out a stalled transfer. Large libraries may take more than
    // 90 seconds over RFCOMM even when both peers keep making progress.
    private BluetoothSocket activeSocket() throws IOException {
        BluetoothSocket peer=socket;
        if(peer==null)throw new java.net.SocketTimeoutException();
        main.removeCallbacks(timeout);
        main.postDelayed(timeout,90000);
        return peer;
    }

    private void disconnect(){
        main.removeCallbacks(timeout);
        BluetoothSocket peer=socket;
        socket=null;
        if(peer!=null)try{peer.close();}catch(IOException ignored){}
    }

    @Override protected void onDestroy(){
        cancelAccept();
        disconnect();
        worker.shutdown();
        super.onDestroy();
    }
}
