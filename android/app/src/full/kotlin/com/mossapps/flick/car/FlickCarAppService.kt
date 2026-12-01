package com.mossapps.flick.car

import androidx.car.app.CarAppService
import androidx.car.app.Session
import androidx.car.app.validation.HostValidator

/** Flick's templated Android Auto media app. */
class FlickCarAppService : CarAppService() {
    override fun createHostValidator(): HostValidator = CarHostAccess.validator(this)

    /** At Car API 9 the manifest theme is ignored unless the app asks for its own. */
    override fun getCarAppThemeSource(): Int = THEME_SOURCE_APP

    override fun onCreateSession(): Session = FlickCarSession()
}
