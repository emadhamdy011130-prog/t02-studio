package com.inkax.t02studio.t02_studio

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.view.animation.DecelerateInterpolator
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView

/**
 * Translucent AirPods-style connection pop-up overlay card launched on connect or test.
 * Programmatic Canvas + layouts avoid fragile XML inflation issues across OEM themes.
 */
class PopupActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val dark = T02StateStore.isPopupDark(this)
        val isDemo = intent?.getBooleanExtra("demo_mode", false) == true
        val alias = intent?.getStringExtra("alias")
            ?.takeIf { it.isNotBlank() } ?: T02StateStore.getAlias(this)

        val leftBat = if (isDemo) 88 else T02StateStore.getLeftBattery(this)
        val rightBat = if (isDemo) 84 else T02StateStore.getRightBattery(this)
        val caseBat = if (isDemo) 72 else T02StateStore.getCaseBattery(this)
        val primaryBat = if (isDemo) 86 else intent?.getIntExtra("battery", T02StateStore.getPrimaryBattery(this))
            ?: T02StateStore.getPrimaryBattery(this)
        val source = if (isDemo) "Demo" else T02StateStore.getBatterySource(this)

        val bgCard = if (dark) Color.parseColor("#F513171F") else Color.parseColor("#F7F5F7FB")
        val borderColor = if (dark) Color.parseColor("#2BFFFFFF") else Color.parseColor("#18000000")
        val textPrimary = if (dark) Color.parseColor("#F2F5F9") else Color.parseColor("#10141C")
        val textMuted = if (dark) Color.parseColor("#8A94A6") else Color.parseColor("#5B6577")
        val accent = Color.parseColor("#00C89A")
        val chipBg = if (dark) Color.parseColor("#1F2836") else Color.parseColor("#E6ECF5")

        val root = FrameLayout(this).apply {
            setBackgroundColor(Color.TRANSPARENT)
            setOnClickListener { finish() }
        }

        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(22), dp(14), dp(22), dp(22))
            isClickable = true
            isFocusable = true
            background = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                cornerRadius = dp(30).toFloat()
                setColor(bgCard)
                setStroke(dp(1), borderColor)
            }
        }

        // Drag handle pill
        val handle = View(this).apply {
            background = GradientDrawable().apply {
                cornerRadius = dp(4).toFloat()
                setColor(if (dark) Color.parseColor("#44FFFFFF") else Color.parseColor("#33000000"))
            }
        }
        card.addView(handle, LinearLayout.LayoutParams(dp(42), dp(4)).apply {
            bottomMargin = dp(14)
        })

        // Source chip + title
        val badge = TextView(this).apply {
            text = if (isDemo) "PREVIEW • DEMO" else "INKAX T02 • ${source.uppercase()}"
            textSize = 10f
            setTextColor(accent)
            typeface = Typeface.DEFAULT_BOLD
            setPadding(dp(10), dp(4), dp(10), dp(4))
            background = GradientDrawable().apply {
                cornerRadius = dp(20).toFloat()
                setColor(chipBg)
            }
        }
        card.addView(badge)

        val title = TextView(this).apply {
            text = alias
            textSize = 24f
            setTextColor(textPrimary)
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
        }
        card.addView(title, LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.WRAP_CONTENT,
            LinearLayout.LayoutParams.WRAP_CONTENT
        ).apply { topMargin = dp(10) })

        // Custom-drawn glossy earbuds + case illustration
        val art = EarbudsArtView(this, dark).apply {
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                dp(128)
            ).apply {
                topMargin = dp(6)
                bottomMargin = dp(8)
            }
        }
        card.addView(art)

        // Battery meters row
        val row = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
        }
        if (leftBat in 0..100 || rightBat in 0..100 || caseBat in 0..100) {
            row.addView(buildBatteryCol("L", leftBat, dark, textPrimary, textMuted, accent))
            row.addView(buildBatteryCol("R", rightBat, dark, textPrimary, textMuted, accent))
            row.addView(buildBatteryCol("CASE", caseBat, dark, textPrimary, textMuted, Color.parseColor("#FFB84D")))
        } else {
            row.addView(
                buildBatteryCol(
                    "HEADSET BATTERY",
                    primaryBat,
                    dark,
                    textPrimary,
                    textMuted,
                    accent
                )
            )
        }
        card.addView(row, LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            LinearLayout.LayoutParams.WRAP_CONTENT
        ).apply { bottomMargin = dp(18) })

        // Action buttons
        val buttons = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
        }
        val dismissBtn = TextView(this).apply {
            text = "Close"
            textSize = 14f
            typeface = Typeface.DEFAULT_BOLD
            setTextColor(textPrimary)
            gravity = Gravity.CENTER
            setPadding(dp(12), dp(13), dp(12), dp(13))
            background = GradientDrawable().apply {
                cornerRadius = dp(16).toFloat()
                setColor(chipBg)
            }
            setOnClickListener { finish() }
        }
        val openBtn = TextView(this).apply {
            text = "Open T02 Studio"
            textSize = 14f
            typeface = Typeface.DEFAULT_BOLD
            setTextColor(Color.parseColor("#081410"))
            gravity = Gravity.CENTER
            setPadding(dp(12), dp(13), dp(12), dp(13))
            background = GradientDrawable().apply {
                cornerRadius = dp(16).toFloat()
                setColor(Color.parseColor("#00E5B0"))
            }
            setOnClickListener {
                startActivity(
                    Intent(this@PopupActivity, MainActivity::class.java).apply {
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
                    }
                )
                finish()
            }
        }
        buttons.addView(dismissBtn, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply {
            marginEnd = dp(8)
        })
        buttons.addView(openBtn, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1.6f))
        card.addView(buttons, LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            LinearLayout.LayoutParams.WRAP_CONTENT
        ))

        val lp = FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT,
            FrameLayout.LayoutParams.WRAP_CONTENT,
            Gravity.BOTTOM
        ).apply {
            setMargins(dp(14), dp(14), dp(14), dp(22))
        }
        root.addView(card, lp)
        setContentView(root)

        card.translationY = dp(240).toFloat()
        card.alpha = 0f
        card.animate()
            .translationY(0f)
            .alpha(1f)
            .setDuration(380)
            .setInterpolator(DecelerateInterpolator(2f))
            .start()
    }

    private fun buildBatteryCol(
        label: String,
        level: Int,
        dark: Boolean,
        textPrimary: Int,
        textMuted: Int,
        accent: Int,
    ): LinearLayout {
        val barColor = when {
            level !in 0..100 -> textMuted
            level <= 20 -> Color.parseColor("#FF5C6C")
            level <= 45 -> Color.parseColor("#FFB84D")
            else -> accent
        }
        return LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)

            val valText = TextView(this@PopupActivity).apply {
                text = if (level in 0..100) "$level%" else "—"
                textSize = 20f
                typeface = Typeface.DEFAULT_BOLD
                setTextColor(textPrimary)
            }
            val bar = View(this@PopupActivity).apply {
                background = GradientDrawable().apply {
                    cornerRadius = dp(6).toFloat()
                    setColor(if (dark) Color.parseColor("#24FFFFFF") else Color.parseColor("#18000000"))
                }
            }
            val barFillWrap = FrameLayout(this@PopupActivity).apply {
                addView(bar, FrameLayout.LayoutParams(dp(58), dp(6)))
                if (level in 0..100) {
                    val w = ((dp(58) * level) / 100f).toInt().coerceAtLeast(dp(4))
                    val fill = View(this@PopupActivity).apply {
                        background = GradientDrawable().apply {
                            cornerRadius = dp(6).toFloat()
                            setColor(barColor)
                        }
                    }
                    addView(fill, FrameLayout.LayoutParams(w, dp(6)))
                }
            }
            val lbl = TextView(this@PopupActivity).apply {
                text = label
                textSize = 11f
                typeface = Typeface.DEFAULT_BOLD
                setTextColor(textMuted)
            }
            addView(valText)
            addView(barFillWrap, LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { topMargin = dp(5); bottomMargin = dp(4) })
            addView(lbl)
        }
    }

    private fun dp(v: Int): Int = (v * resources.displayMetrics.density).toInt()

    private class EarbudsArtView(context: Context, private val dark: Boolean) : View(context) {
        private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        override fun onDraw(canvas: Canvas) {
            super.onDraw(canvas)
            val cx = width / 2f
            val cy = height / 2f

            // Subtle mint halo
            paint.shader = null
            paint.color = if (dark) Color.parseColor("#2200E5B0") else Color.parseColor("#1E00C89A")
            canvas.drawCircle(cx, cy, height * 0.48f, paint)

            // Draw two sleek stems side by side + mini case center
            drawBud(canvas, cx - width * 0.22f, cy - 8f, isLeft = true)
            drawBud(canvas, cx + width * 0.22f, cy - 8f, isLeft = false)
            drawCase(canvas, cx, cy + height * 0.14f)
        }

        private fun drawBud(canvas: Canvas, cx: Float, cy: Float, isLeft: Boolean) {
            val scale = height / 130f
            val whiteGrad = LinearGradient(
                cx - 22f * scale, cy - 30f * scale,
                cx + 22f * scale, cy + 40f * scale,
                intArrayOf(Color.WHITE, Color.parseColor("#D8DEE8")),
                null,
                Shader.TileMode.CLAMP
            )
            paint.shader = whiteGrad
            val stemX = if (isLeft) cx - 10f * scale else cx - 4f * scale
            canvas.drawRoundRect(
                RectF(stemX, cy - 4f * scale, stemX + 14f * scale, cy + 46f * scale),
                7f * scale, 7f * scale, paint
            )
            val headShift = if (isLeft) 7f * scale else -7f * scale
            canvas.drawOval(
                RectF(cx - 20f * scale + headShift, cy - 30f * scale, cx + 20f * scale + headShift, cy + 4f * scale),
                paint
            )
            paint.shader = null
            paint.color = Color.parseColor("#1A202C")
            val speakerX = if (isLeft) cx + 17f * scale else cx - 17f * scale
            canvas.drawCircle(speakerX, cy - 13f * scale, 5.5f * scale, paint)
            paint.color = Color.parseColor("#00E5B0")
            canvas.drawCircle(cx + headShift * 0.15f, cy + 36f * scale, 2.5f * scale, paint)
        }

        private fun drawCase(canvas: Canvas, cx: Float, cy: Float) {
            val scale = height / 130f
            val rect = RectF(cx - 32f * scale, cy - 22f * scale, cx + 32f * scale, cy + 28f * scale)
            paint.shader = LinearGradient(
                rect.left, rect.top, rect.right, rect.bottom,
                intArrayOf(Color.WHITE, Color.parseColor("#CBD3E0")),
                null,
                Shader.TileMode.CLAMP
            )
            canvas.drawRoundRect(rect, 18f * scale, 18f * scale, paint)
            paint.shader = null
            paint.color = Color.parseColor("#8A94A6")
            paint.strokeWidth = 2f * scale
            canvas.drawLine(rect.left + 8f * scale, cy - 2f * scale, rect.right - 8f * scale, cy - 2f * scale, paint)
            paint.color = Color.parseColor("#00E5B0")
            canvas.drawCircle(cx, cy + 10f * scale, 3f * scale, paint)
        }
    }
}
