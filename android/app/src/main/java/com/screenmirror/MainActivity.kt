package com.screenmirror

import android.content.Context
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.Toast
import androidx.appcompat.app.AppCompatActivity
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.Response
import okhttp3.WebSocket
import okhttp3.WebSocketListener
import okio.ByteString

class MainActivity : AppCompatActivity() {

    private lateinit var ipInput: EditText
    private lateinit var connectButton: Button
    private lateinit var mirrorView: MirrorView
    private lateinit var setupLayout: LinearLayout

    private var client: OkHttpClient? = null
    private var webSocket: WebSocket? = null
    private var isConnected = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        // Keep screen on while using the mirroring app
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        
        // Build the layout programmatically
        val rootLayout = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
        }

        setupLayout = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply {
                setMargins(16, 16, 16, 16)
            }
        }

        ipInput = EditText(this).apply {
            hint = "Enter Server IP (e.g. 192.168.1.50 or localhost)"
            setText("localhost") // Default to localhost (perfect for USB ADB reverse)
            layoutParams = LinearLayout.LayoutParams(
                0,
                LinearLayout.LayoutParams.WRAP_CONTENT,
                1.0f
            )
        }

        connectButton = Button(this).apply {
            text = "Connect"
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
            setOnClickListener {
                if (isConnected) {
                    disconnect()
                } else {
                    connect()
                }
            }
        }

        setupLayout.addView(ipInput)
        setupLayout.addView(connectButton)

        mirrorView = MirrorView(this).apply {
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.MATCH_PARENT
            )
            visibility = View.GONE
            
            // Set up input event forwarding to the server
            onInputEvent = { jsonEvent ->
                webSocket?.send(jsonEvent)
            }
        }

        rootLayout.addView(setupLayout)
        rootLayout.addView(mirrorView)
        setContentView(rootLayout)
    }

    private fun connect() {
        val ip = ipInput.text.toString().trim()
        if (ip.isEmpty()) {
            Toast.makeText(this, "Please enter an IP address", Toast.LENGTH_SHORT).show()
            return
        }

        val url = "ws://$ip:8080"
        val request = Request.Builder().url(url).build()
        client = OkHttpClient()
        
        connectButton.isEnabled = false
        connectButton.text = "Connecting..."
        
        webSocket = client?.newWebSocket(request, object : WebSocketListener() {
            override fun onOpen(webSocket: WebSocket, response: Response) {
                runOnUiThread {
                    isConnected = true
                    connectButton.isEnabled = true
                    connectButton.text = "Disconnect"
                    setupLayout.visibility = View.GONE // Hide setup UI
                    mirrorView.visibility = View.VISIBLE // Show screen
                    
                    // Hide status bar and enter fullscreen mode
                    window.decorView.systemUiVisibility = (
                        View.SYSTEM_UI_FLAG_FULLSCREEN or
                        View.SYSTEM_UI_FLAG_HIDE_NAVIGATION or
                        View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                    )
                    
                    Toast.makeText(this@MainActivity, "Connected to MacBook", Toast.LENGTH_SHORT).show()
                }
            }

            override fun onMessage(webSocket: WebSocket, bytes: ByteString) {
                // Decode and draw JPEG frame
                mirrorView.updateFrame(bytes.toByteArray())
            }

            override fun onFailure(webSocket: WebSocket, t: Throwable, response: Response?) {
                runOnUiThread {
                    t.printStackTrace()
                    Toast.makeText(this@MainActivity, "Connection failed: ${t.message}", Toast.LENGTH_LONG).show()
                    disconnect()
                }
            }

            override fun onClosed(webSocket: WebSocket, code: Int, reason: String) {
                runOnUiThread {
                    Toast.makeText(this@MainActivity, "Connection closed", Toast.LENGTH_SHORT).show()
                    disconnect()
                }
            }
        })
    }

    private fun disconnect() {
        webSocket?.close(1000, "User disconnect")
        webSocket = null
        client = null
        isConnected = false
        
        connectButton.isEnabled = true
        connectButton.text = "Connect"
        setupLayout.visibility = View.VISIBLE
        mirrorView.visibility = View.GONE
        
        // Exit fullscreen mode
        window.decorView.systemUiVisibility = View.SYSTEM_UI_FLAG_VISIBLE
    }

    override fun onDestroy() {
        super.onDestroy()
        disconnect()
    }
}
