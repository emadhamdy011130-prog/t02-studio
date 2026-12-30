package com.inkax.t02studio.t02_studio

/**
 * Decodes Apple Continuity / Proximity Pairing BLE Manufacturer Specific Data (0x004C).
 * Many JL6973 / AirPods-clone earbuds (including some Inkax T02 firmware batches)
 * broadcast type 0x07 frames with Left / Right / Case battery & charging status.
 */
object AppleProximityParser {
    const val APPLE_COMPANY_ID = 0x004C

    data class ProximityPacket(
        val type: Int,
        val modelId: String,
        val modelLabel: String,
        val leftBattery: Int,
        val rightBattery: Int,
        val caseBattery: Int,
        val chargingLeft: Boolean,
        val chargingRight: Boolean,
        val chargingCase: Boolean,
        val inEarLeft: Boolean,
        val inEarRight: Boolean,
        val lidOpenCount: Int,
        val rawHex: String,
    ) {
        fun toMap(address: String, rssi: Int): Map<String, Any?> = mapOf(
            "address" to address,
            "rssi" to rssi,
            "type" to String.format("0x%02X", type),
            "modelId" to modelId,
            "modelLabel" to modelLabel,
            "leftBattery" to leftBattery,
            "rightBattery" to rightBattery,
            "caseBattery" to caseBattery,
            "chargingLeft" to chargingLeft,
            "chargingRight" to chargingRight,
            "chargingCase" to chargingCase,
            "inEarLeft" to inEarLeft,
            "inEarRight" to inEarRight,
            "lidOpenCount" to lidOpenCount,
            "rawHex" to rawHex,
            "timestampMs" to System.currentTimeMillis(),
        )
    }

    fun parse(data: ByteArray?): ProximityPacket? {
        if (data == null || data.size < 10) return null
        val type = data[0].toInt() and 0xFF
        val length = data[1].toInt() and 0xFF
        if (type != 0x07 || length < 0x09 || data.size < 10) return null

        val hex = data.joinToString(" ") { String.format("%02X", it.toInt() and 0xFF) }
        val modelHi = data[3].toInt() and 0xFF
        val modelLo = data[4].toInt() and 0xFF
        val modelId = String.format("%02X%02X", modelHi, modelLo)
        val modelLabel = when (modelId) {
            "0220" -> "AirPods 1st Gen / Clone"
            "0F20" -> "AirPods 2nd Gen / Clone"
            "1320" -> "AirPods 3rd Gen / Clone"
            "0E20" -> "AirPods Pro / Clone"
            "1420" -> "AirPods Pro 2 / Clone"
            "0A20" -> "AirPods Max / Clone"
            else -> "Proximity Clone ($modelId)"
        }

        val statusByte = data[5].toInt() and 0xFF
        val isLeftFlipped = (statusByte and 0x20) == 0

        val podsByte = data[6].toInt() and 0xFF
        val nibA = (podsByte shr 4) and 0x0F
        val nibB = podsByte and 0x0F

        val rawLeft = if (isLeftFlipped) nibB else nibA
        val rawRight = if (isLeftFlipped) nibA else nibB

        val caseAndFlags = data[7].toInt() and 0xFF
        val rawCase = caseAndFlags and 0x0F
        val flags = (caseAndFlags shr 4) and 0x0F

        val leftBat = decodeBatteryNibble(rawLeft)
        val rightBat = decodeBatteryNibble(rawRight)
        val caseBat = decodeBatteryNibble(rawCase)

        val chargingA = (flags and 0x01) != 0
        val chargingB = (flags and 0x02) != 0
        val chargingCase = (flags and 0x04) != 0

        val chargingLeft = if (isLeftFlipped) chargingB else chargingA
        val chargingRight = if (isLeftFlipped) chargingA else chargingB

        val inEarA = (statusByte and 0x02) != 0
        val inEarB = (statusByte and 0x08) != 0
        val inEarLeft = if (isLeftFlipped) inEarB else inEarA
        val inEarRight = if (isLeftFlipped) inEarA else inEarB

        val lidOpenCount = if (data.size > 8) data[8].toInt() and 0xFF else 0

        return ProximityPacket(
            type = type,
            modelId = modelId,
            modelLabel = modelLabel,
            leftBattery = leftBat,
            rightBattery = rightBat,
            caseBattery = caseBat,
            chargingLeft = chargingLeft,
            chargingRight = chargingRight,
            chargingCase = chargingCase,
            inEarLeft = inEarLeft,
            inEarRight = inEarRight,
            lidOpenCount = lidOpenCount,
            rawHex = hex,
        )
    }

    private fun decodeBatteryNibble(nibble: Int): Int {
        if (nibble !in 0..10) return -1
        return (nibble * 10).coerceIn(0, 100)
    }
}
