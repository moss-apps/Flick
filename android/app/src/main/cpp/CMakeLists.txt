cmake_minimum_required(VERSION 3.22)
project(flick_discord CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# The Discord Social SDK is proprietary and is not committed to this repo.
# Drop the Android package in as android/app/libs/discord_partner_sdk.aar and
# configure an application ID (see docs/DISCORD_RICH_PRESENCE.md). Gradle passes
# FLICK_DISCORD_SDK_ENABLED=true only when both are present, so the Gradle
# dependency, Prefab package and native bridge always stay in sync. Otherwise
# build a no-op bridge so the app still compiles and Flutter reports presence as
# unavailable.
if(FLICK_DISCORD_SDK_ENABLED)
    message(STATUS "Flick: Discord Social SDK enabled, building rich presence bridge")
    # The AAR publishes its headers and native library through Prefab, so the
    # target carries the include paths and libdiscord_partner_sdk.so.
    find_package(discord_partner_sdk REQUIRED CONFIG)

    add_library(flick_discord SHARED discord_presence.cpp)
    target_link_libraries(flick_discord discord_partner_sdk::discord_partner_sdk log)
else()
    message(STATUS "Flick: Discord Social SDK disabled, building no-op bridge")
    add_library(flick_discord SHARED discord_presence_stub.cpp)
    target_link_libraries(flick_discord log)
endif()
