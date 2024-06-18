package com.example.userlive

import androidx.activity.result.ActivityResultLauncher
import androidx.activity.result.contract.ActivityResultContracts
import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.*
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.os.IBinder
import android.provider.Settings
import android.util.Log
import android.widget.Toast
import androidx.appcompat.app.AppCompatActivity
import androidx.core.app.ActivityCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity(), LocationCallback {

    private val REQUIRED_PERMISSIONS = mutableListOf(
        Manifest.permission.ACCESS_COARSE_LOCATION,
        Manifest.permission.ACCESS_FINE_LOCATION,
    ).apply {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            add(Manifest.permission.POST_NOTIFICATIONS)
        }
    }.toTypedArray()

    private val networkEventChannel = "com.example.locationconnectivity"
    private var attachEvent: EventChannel.EventSink? = null

    private lateinit var requestPermissionLauncher: ActivityResultLauncher<Array<String>>

    private var locationService: LocationService? = null
    private var isServiceBound = false

    private val serviceConnection = object : ServiceConnection {
        override fun onServiceConnected(name: ComponentName?, service: IBinder?) {
            val binder = service as LocationService.LocalBinder
            locationService = binder.getService()
            locationService?.setLocationCallback(this@MainActivity)
            isServiceBound = true
        }

        override fun onServiceDisconnected(name: ComponentName?) {
            locationService = null
            isServiceBound = false
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                "location",
                "Location",
                NotificationManager.IMPORTANCE_LOW
            )
            val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            notificationManager.createNotificationChannel(channel)
        }

        // Start the location service automatically
        startLocationService()

        requestPermissionLauncher = registerForActivityResult(
            ActivityResultContracts.RequestMultiplePermissions()
        ) { isGranted: Map<String, Boolean> ->
            Log.i("isGranted", isGranted.toString())
            if (isGranted.containsValue(false)) {
                Toast.makeText(this@MainActivity, "Permission not granted", Toast.LENGTH_LONG).show()
            } else {
                // Location service is already started
            }
        }
    }

    private fun startLocationService() {
        val locationManager = getSystemService(Context.LOCATION_SERVICE) as LocationManager
        val isEnabled = locationManager.isProviderEnabled(LocationManager.GPS_PROVIDER) || locationManager.isProviderEnabled(
            LocationManager.NETWORK_PROVIDER
        )
        if (isEnabled) {
            val serviceIntent = Intent(this@MainActivity, LocationService::class.java).apply {
                action = LocationService.ACTION_START
            }
            startService(serviceIntent)
            bindService(serviceIntent, serviceConnection, Context.BIND_AUTO_CREATE)
        } else {
            val intent = Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS)
            startActivity(intent)
            Toast.makeText(this@MainActivity, "Enable location", Toast.LENGTH_LONG).show()
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            networkEventChannel
        ).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(args: Any?, events: EventChannel.EventSink) {
                    Log.w("TAG_NAME", "Adding listener")
                    attachEvent = events
                }

                override fun onCancel(args: Any?) {
                    Log.w("TAG_NAME", "Cancelling listener")
                    attachEvent = null
                }
            }
        )
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "locationPlatform"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getLocation" -> {
                    requestPermissionLauncher.launch(REQUIRED_PERMISSIONS)
                }

                "stopLocation" -> {
                    Intent(this@MainActivity.applicationContext, LocationService::class.java).apply {
                        action = LocationService.ACTION_STOP
                        startService(this)
                    }
                }

                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    override fun onLocationUpdated(latitude: Double, longitude: Double) {
        runOnUiThread {
            Log.i("attachEvent", "${attachEvent}")
            attachEvent?.success(mapOf("latitude" to latitude, "longitude" to longitude))
        }
    }
}
