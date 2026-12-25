package app.granny;
import android.app.*;
import android.content.*;
import android.net.Uri;
import android.os.Bundle;
import android.webkit.*;
import android.widget.*;
import java.io.*;

public class Main extends Activity {
  static final String BASE="https://appassets.androidplatform.net/";
  WebView web;
  PermissionRequest pending;

  public void onCreate(Bundle state){
    super.onCreate(state);
    web=new WebView(this);
    setContentView(web);
    web.setOnApplyWindowInsetsListener((v,i)->{
      v.setPadding(0,i.getSystemWindowInsetTop(),0,i.getSystemWindowInsetBottom());
      return i;
    });
    WebSettings settings=web.getSettings();
    settings.setJavaScriptEnabled(true);
    settings.setDomStorageEnabled(true);
    settings.setAllowFileAccess(false);
    settings.setAllowContentAccess(false);
    web.setWebViewClient(new WebViewClient(){
      public WebResourceResponse shouldInterceptRequest(WebView view,WebResourceRequest r){
        String url=r.getUrl().toString();
        if(url.startsWith("https://")&&!url.startsWith(BASE))return null;
        if(url.equals(BASE+"index.html"))try{
          return new WebResourceResponse("text/html","UTF-8",getAssets().open("index.html"));
        }catch(IOException ignored){}
        return new WebResourceResponse("text/plain","UTF-8",null);
      }
      public boolean shouldOverrideUrlLoading(WebView view,WebResourceRequest r){
        Uri uri=r.getUrl();
        try{
          if(uri.toString().matches("tel:[+]?[1-9][0-9]{7,14}"))startActivity(new Intent(Intent.ACTION_DIAL,uri));
          else if("https".equals(uri.getScheme())&&"wa.me".equals(uri.getHost()))startActivity(new Intent(Intent.ACTION_VIEW,uri));
        }catch(ActivityNotFoundException ex){Toast.makeText(Main.this,"No compatible app installed",Toast.LENGTH_LONG).show();}
        return true;
      }
    });
    web.setWebChromeClient(new WebChromeClient(){
      public void onPermissionRequest(PermissionRequest p){
        if(!BASE.equals(p.getOrigin().toString())||!java.util.Arrays.asList(p.getResources()).contains(PermissionRequest.RESOURCE_AUDIO_CAPTURE)){p.deny();return;}
        if(checkSelfPermission("android.permission.RECORD_AUDIO")==0)p.grant(new String[]{PermissionRequest.RESOURCE_AUDIO_CAPTURE});
        else {pending=p;requestPermissions(new String[]{"android.permission.RECORD_AUDIO"},1);}
      }
      public void onPermissionRequestCanceled(PermissionRequest p){if(pending==p)pending=null;}
    });

    web.loadUrl(BASE+"index.html");
  }
  public void onRequestPermissionsResult(int n,String[] permissions,int[] results){
    if(pending!=null){
      if(results.length>0&&results[0]==0)pending.grant(new String[]{PermissionRequest.RESOURCE_AUDIO_CAPTURE});else pending.deny();
      pending=null;
    }
  }
  public void onPause(){web.onPause();super.onPause();}
  public void onResume(){super.onResume();web.onResume();}
  public void onDestroy(){web.destroy();super.onDestroy();}
}
