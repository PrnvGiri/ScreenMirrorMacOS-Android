package com.screenmirror

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Rect
import android.util.AttributeSet
import android.view.MotionEvent
import android.view.View
import org.json.JSONObject
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class MirrorView @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0
) : View(context, attrs, defStyleAttr) {

    private var currentBitmap: Bitmap? = null
    private val paint = Paint(Paint.FILTER_BITMAP_FLAG)
    private val executor: ExecutorService = Executors.newSingleThreadExecutor()

    // Callback function to send input event JSONs back to the server
    var onInputEvent: ((String) -> Unit)? = null

    fun updateFrame(jpegBytes: ByteArray) {
        executor.submit {
            try {
                val bitmap = BitmapFactory.decodeByteArray(jpegBytes, 0, jpegBytes.size)
                if (bitmap != null) {
                    val oldBitmap = currentBitmap
                    currentBitmap = bitmap
                    postInvalidate()
                    // Recycle old bitmap to prevent memory leak / OOM
                    oldBitmap?.recycle()
                }
            } catch (e: Exception) {
                e.printStackTrace()
            }
        }
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        currentBitmap?.let { bitmap ->
            val src = Rect(0, 0, bitmap.width, bitmap.height)
            val dst = Rect(0, 0, width, height)
            canvas.drawBitmap(bitmap, src, dst, paint)
        }
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        handleMotionEvent(event, false)
        return true
    }

    override fun onGenericMotionEvent(event: MotionEvent): Boolean {
        // Handle S Pen hover events
        if (event.actionMasked == MotionEvent.ACTION_HOVER_MOVE ||
            event.actionMasked == MotionEvent.ACTION_HOVER_ENTER ||
            event.actionMasked == MotionEvent.ACTION_HOVER_EXIT) {
            handleMotionEvent(event, true)
            return true
        }
        return super.onGenericMotionEvent(event)
    }

    private fun handleMotionEvent(event: MotionEvent, isHover: Boolean) {
        val action = event.actionMasked
        val actionStr = when {
            isHover && action == MotionEvent.ACTION_HOVER_MOVE -> "hover"
            action == MotionEvent.ACTION_DOWN || action == MotionEvent.ACTION_POINTER_DOWN -> "down"
            action == MotionEvent.ACTION_MOVE -> "move"
            action == MotionEvent.ACTION_UP || action == MotionEvent.ACTION_POINTER_UP -> "up"
            else -> return
        }

        // Normalize coordinates to 0.0 - 1.0 range
        val normalizedX = event.x / width.toFloat()
        val normalizedY = event.y / height.toFloat()

        // S Pen stylus tool type checking
        val toolType = event.getToolType(0)
        val toolTypeStr = if (toolType == MotionEvent.TOOL_TYPE_STYLUS || toolType == MotionEvent.TOOL_TYPE_ERASER) {
            "stylus"
        } else {
            "finger"
        }

        // Get S Pen stylus pressure
        val pressure = if (toolTypeStr == "stylus") {
            event.getPressure(0).toDouble()
        } else {
            1.0 // Default full pressure for finger touch
        }

        // Construct JSON payload
        val eventJson = JSONObject().apply {
            put("action", actionStr)
            put("x", normalizedX.toDouble())
            put("y", normalizedY.toDouble())
            put("pressure", pressure)
            put("toolType", toolTypeStr)
        }.toString()

        onInputEvent?.invoke(eventJson)
    }
}
