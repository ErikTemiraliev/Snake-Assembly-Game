
package com.example.pcmobilecommunication

import android.os.Bundle
import android.widget.Button
import android.widget.EditText
import android.widget.TextView
import androidx.appcompat.app.AppCompatActivity
import java.io.BufferedWriter
import java.io.OutputStreamWriter
import java.net.InetSocketAddress
import java.net.Socket
import java.nio.charset.StandardCharsets
import java.util.concurrent.Executors

class MainActivity : AppCompatActivity() {

    companion object {
        private const val SERVER_HOST = "10.0.2.2"
        private const val SERVER_PORT = 5000
    }

    private val executor = Executors.newCachedThreadPool()

    @Volatile
    private var clientSocket: Socket? = null

    @Volatile
    private var writer: BufferedWriter? = null

    private lateinit var txtStatus: TextView
    private lateinit var txtMessages: TextView
    private lateinit var edtMessage: EditText
    private lateinit var btnSend: Button

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)

        txtStatus = findViewById(R.id.txtStatus)
        txtMessages = findViewById(R.id.txtMessages)
        edtMessage = findViewById(R.id.edtMessage)
        btnSend = findViewById(R.id.btnSend)

        btnSend.setOnClickListener {
            sendMessage()
        }

        connectToServer()
    }

    private fun connectToServer() {
        updateStatus("Connecting...", "#FF9800")

        executor.execute {
            try {
                val socket = Socket()
                socket.connect(
                    InetSocketAddress(SERVER_HOST, SERVER_PORT),
                    5000
                )

                clientSocket = socket

                writer = BufferedWriter(
                    OutputStreamWriter(
                        socket.getOutputStream(),
                        StandardCharsets.UTF_8
                    )
                )

                runOnUiThread {
                    updateStatus("Connected", "#2E7D32")
                    addMessage("Connected to PC server!")
                }

                val reader = socket.getInputStream()
                    .bufferedReader(StandardCharsets.UTF_8)

                while (true) {
                    val message = reader.readLine() ?: break

                    runOnUiThread {
                        addMessage("PC: $message")
                    }
                }

            } catch (e: Exception) {
                runOnUiThread {
                    updateStatus("Disconnected", "#D32F2F")
                    addMessage("Connection error: ${e.message}")
                }
            }
        }
    }

    private fun sendMessage() {
        val message = edtMessage.text.toString().trim()

        if (message.isEmpty()) return

        executor.execute {
            try {
                val output = writer
                    ?: throw IllegalStateException("Not connected")

                synchronized(output) {
                    output.write(message)
                    output.newLine()
                    output.flush()
                }

                runOnUiThread {
                    addMessage("You: $message")
                    edtMessage.text.clear()
                }

            } catch (e: Exception) {
                runOnUiThread {
                    addMessage("Send failed: ${e.message}")
                }
            }
        }
    }

    private fun updateStatus(status: String, color: String) {
        txtStatus.text = status
        txtStatus.setTextColor(android.graphics.Color.parseColor(color))
    }

    private fun addMessage(message: String) {
        txtMessages.append("\n$message")
    }

    override fun onDestroy() {
        super.onDestroy()

        try {
            clientSocket?.close()
        } catch (_: Exception) {
        }

        executor.shutdownNow()
    }
}
