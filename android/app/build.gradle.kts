import java.io.FileInputStream
import java.util.Properties
val p=Properties(); val f=rootProject.file("key.properties"); val hasKey=f.exists(); if(hasKey)p.load(FileInputStream(f))
plugins { id("com.android.application"); id("org.jetbrains.kotlin.android"); id("dev.flutter.flutter-gradle-plugin") }
android {
  namespace="app.pinlog"; compileSdk=flutter.compileSdkVersion; ndkVersion=flutter.ndkVersion
  compileOptions { sourceCompatibility=JavaVersion.VERSION_17; targetCompatibility=JavaVersion.VERSION_17 }
  defaultConfig { applicationId="app.pinlog"; minSdk=flutter.minSdkVersion; targetSdk=flutter.targetSdkVersion; versionCode=flutter.versionCode; versionName=flutter.versionName }
  if(hasKey) signingConfigs { create("release") { keyAlias=p["keyAlias"] as String; keyPassword=p["keyPassword"] as String; storeFile=rootProject.file(p["storeFile"] as String); storePassword=p["storePassword"] as String } }
  buildTypes { release { signingConfig=if(hasKey) signingConfigs.getByName("release") else signingConfigs.getByName("debug") } }
}
kotlin { compilerOptions { jvmTarget=org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17 } }
flutter { source="../.." }
