package com.paadal.app.paadal

import com.ryanheise.audioservice.AudioServiceActivity

// AudioServiceActivity (not plain FlutterActivity) so tapping the media
// notification/lock-screen card reopens the app correctly.
class MainActivity : AudioServiceActivity()
