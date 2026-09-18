package com.example.routino

// Required by local_auth — the BiometricPrompt used internally by
// AndroidX Biometric needs a FragmentActivity host, not a plain Activity.
import io.flutter.embedding.android.FlutterFragmentActivity

class MainActivity : FlutterFragmentActivity()
