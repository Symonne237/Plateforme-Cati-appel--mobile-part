package com.example.calling_app

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.media.MediaRecorder
import android.net.Uri
import android.os.Bundle
import android.os.Environment
import android.provider.Settings
import android.util.Log
import androidx.annotation.NonNull
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.text.SimpleDateFormat
import java.util.*

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.app/phone"
    private val RECORD_REQUEST_CODE = 101
    private var mediaRecorder: MediaRecorder? = null
    private var audioFilePath: String? = null
    private var callStartTime: Long = 0
    private var isRecording = false

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "startCall" -> {
                    val phoneNumber = call.argument<String>("phoneNumber") ?: ""
                    val userID = call.argument<String>("userID") ?: ""
                    val userName = call.argument<String>("userName") ?: ""
                    
                    if (checkPermissions()) {
                        try {
                            audioFilePath = startRecording(userID, phoneNumber)
                            makeCall(phoneNumber)
                            callStartTime = System.currentTimeMillis()
                            isRecording = true
                            result.success(audioFilePath)
                        } catch (e: Exception) {
                            Log.e("MainActivity", "Error starting call: ${e.message}")
                            result.error("CALL_ERROR", "Error starting call", null)
                        }
                    } else {
                        requestPermissions()
                        result.error("PERMISSION_DENIED", "Permissions not granted", null)
                    }
                }
                "stopRecording" -> {
                    if (isRecording) {
                        stopRecording()
                        val duration = System.currentTimeMillis() - callStartTime
                        result.success(mapOf(
                            "filePath" to audioFilePath,
                            "duration" to duration
                        ))
                    } else {
                        result.success(mapOf(
                            "filePath" to null,
                            "duration" to 0
                        ))
                    }
                    isRecording = false
                }
                "checkPermissions" -> {
                    result.success(checkPermissions())
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun makeCall(phoneNumber: String) {
        val callIntent = Intent(Intent.ACTION_CALL).apply {
            data = Uri.parse("tel:${phoneNumber.filter { it.isDigit() || it == '+' }}")
            flags = Intent.FLAG_ACTIVITY_NEW_TASK
        }
        
        if (ActivityCompat.checkSelfPermission(
                this,
                Manifest.permission.CALL_PHONE
            ) == PackageManager.PERMISSION_GRANTED
        ) {
            startActivity(callIntent)
        }
    }

    private fun startRecording(userId: String, phoneNumber: String): String {
        mediaRecorder = MediaRecorder().apply {
            setAudioSource(MediaRecorder.AudioSource.VOICE_COMMUNICATION)
            setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            setAudioEncoder(MediaRecorder.AudioEncoder.HE_AAC)
            setAudioEncodingBitRate(16000)
            setAudioSamplingRate(16000)
            
            val file = createAudioFile(userId, phoneNumber)
            audioFilePath = file.absolutePath
            setOutputFile(audioFilePath)
            
            try {
                prepare()
                start()
                return file.absolutePath
            } catch (e: IOException) {
                Log.e("AudioRecorder", "prepare() failed: ${e.message}")
                throw e
            } catch (e: IllegalStateException) {
                Log.e("AudioRecorder", "start() failed: ${e.message}")
                throw e
            }
        }
    }

    private fun stopRecording() {
        try {
            mediaRecorder?.apply {
                try {
                    stop()
                } catch (e: IllegalStateException) {
                    Log.e("AudioRecorder", "stop() failed: ${e.message}")
                } finally {
                    release()
                }
            }
        } catch (e: Exception) {
            Log.e("AudioRecorder", "Error stopping: ${e.message}")
        } finally {
            mediaRecorder = null
        }
    }

    private fun createAudioFile(userId: String, phoneNumber: String): File {
        val timeStamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.getDefault()).format(Date())
        val fileName = "AUD_${userId}_${phoneNumber}_$timeStamp.m4a"
        
        val storageDir = getExternalFilesDir(Environment.DIRECTORY_MUSIC)
        if (storageDir != null && !storageDir.exists()) {
            storageDir.mkdirs()
        }
        return File(storageDir, fileName)
    }

    private fun checkPermissions(): Boolean {
        val permissions = arrayOf(
            Manifest.permission.RECORD_AUDIO,
            Manifest.permission.CALL_PHONE
        )
        
        return permissions.all {
            ContextCompat.checkSelfPermission(this, it) == PackageManager.PERMISSION_GRANTED
        }
    }

    private fun requestPermissions() {
        val permissions = arrayOf(
            Manifest.permission.RECORD_AUDIO,
            Manifest.permission.CALL_PHONE
        )
        
        ActivityCompat.requestPermissions(this, permissions, RECORD_REQUEST_CODE)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == RECORD_REQUEST_CODE) {
            if (grantResults.all { it == PackageManager.PERMISSION_GRANTED }) {
                Log.d("Permissions", "All permissions granted")
            } else {
                val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = Uri.fromParts("package", packageName, null)
                }
                startActivity(intent)
            }
        }
    }
}