package com.mossapps.flick

/** PCM goes straight from AudioRecord to Rust, never through a Flutter channel. */
internal object AppRouterNative {
    external fun nativeStart(): String?
    external fun nativePushPcm(samples: ShortArray, count: Int): Int
    external fun nativeStatus(): String
    /** True only after Rust has drained and relinquished its duplicated USB fd. */
    external fun nativeStop(): Boolean
}
