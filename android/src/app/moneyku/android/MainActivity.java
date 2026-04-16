package app.moneyku.android;

import android.app.Activity;
import android.content.Intent;
import android.graphics.Color;
import android.net.Uri;
import android.os.Bundle;
import android.view.Window;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;

import java.io.File;
import java.net.HttpURLConnection;
import java.net.URL;

public class MainActivity extends Activity {
    private static final String PORT = "38451";
    private static final String BASE_URL = "http://127.0.0.1:" + PORT;
    private WebView webView;
    private Process serverProcess;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        Window window = getWindow();
        window.setStatusBarColor(Color.parseColor("#070B14"));
        window.setNavigationBarColor(Color.parseColor("#070B14"));

        webView = new WebView(this);
        webView.setBackgroundColor(Color.parseColor("#070B14"));
        WebSettings settings = webView.getSettings();
        settings.setJavaScriptEnabled(true);
        settings.setDomStorageEnabled(true);
        settings.setDatabaseEnabled(true);
        settings.setLoadWithOverviewMode(true);
        settings.setUseWideViewPort(true);

        webView.setWebChromeClient(new WebChromeClient());
        webView.setWebViewClient(new WebViewClient() {
            @Override
            public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest request) {
                Uri uri = request.getUrl();
                if (uri != null && "127.0.0.1".equals(uri.getHost())) {
                    return false;
                }
                if (uri != null) {
                    startActivity(new Intent(Intent.ACTION_VIEW, uri));
                }
                return true;
            }
        });

        setContentView(webView);
        startRustServerAndLoad();
    }

    private boolean isServerAlive() {
        try {
            HttpURLConnection conn = (HttpURLConnection) new URL(BASE_URL + "/api/health").openConnection();
            conn.setConnectTimeout(250);
            conn.setReadTimeout(250);
            return conn.getResponseCode() == 200;
        } catch (Exception ignored) {
            return false;
        }
    }

    private void startRustServerAndLoad() {
        new Thread(() -> {
            if (!isServerAlive()) {
                try {
                    String binPath = getApplicationInfo().nativeLibraryDir + "/libmoneyku_srv.so";
                    ProcessBuilder pb = new ProcessBuilder(binPath);
                    pb.environment().put("MONEYKU_DATA_DIR", new File(getFilesDir(), "data").getAbsolutePath());
                    pb.environment().put("MONEYKU_ADDR", "127.0.0.1:" + PORT);
                    pb.redirectErrorStream(true);
                    serverProcess = pb.start();
                } catch (Exception e) {
                    e.printStackTrace();
                }
                for (int i = 0; i < 40; i++) {
                    if (isServerAlive()) break;
                    try { Thread.sleep(100); } catch (InterruptedException ignored) {}
                }
            }
            runOnUiThread(() -> webView.loadUrl(BASE_URL + "/dashboard"));
        }).start();
    }

    @Override
    public void onBackPressed() {
        if (webView != null && webView.canGoBack()) {
            webView.goBack();
        } else {
            super.onBackPressed();
        }
    }

    @Override
    protected void onDestroy() {
        if (serverProcess != null) {
            serverProcess.destroy();
        }
        super.onDestroy();
    }
}
