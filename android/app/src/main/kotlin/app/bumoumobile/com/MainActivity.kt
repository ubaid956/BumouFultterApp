package app.bumoumobile.com

import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import android.util.Log

class MainActivity: FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        try {
            super.onCreate(savedInstanceState)
            Log.d("MainActivity", "Activity created successfully")
        } catch (e: Exception) {
            Log.e("MainActivity", "Error during activity creation: ${e.message}", e)
        }
    }
}
