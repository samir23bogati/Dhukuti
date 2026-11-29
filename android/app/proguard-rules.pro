# ==============================================================================
# R8 Full Mode Optimizations for Memory & Performance
# ==============================================================================

# Enable aggressive optimizations
-optimizationpasses 10
-allowaccessmodification
-overloadaggressively
-repackageclasses ''
-flattenpackagehierarchy ''

# Remove logging in release builds
-assumenosideeffects class android.util.Log {
    public static *** d(...);
    public static *** v(...);
    public static *** i(...);
    public static *** w(...);
}

# Remove assertions
-assumenosideeffects class java.lang.Class {
    public static boolean desiredAssertionStatus();
}

# ==============================================================================
# Flutter
# ==============================================================================
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# ==============================================================================
# Firebase / Google
# ==============================================================================
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.firebase.**
-dontwarn com.google.android.gms.**

# ==============================================================================
# Play Core / deferred components (referenced by Flutter, unused in this app)
# ==============================================================================
-dontwarn com.google.android.play.core.splitcompat.SplitCompatApplication
-dontwarn com.google.android.play.core.splitinstall.SplitInstallException
-dontwarn com.google.android.play.core.splitinstall.SplitInstallManager
-dontwarn com.google.android.play.core.splitinstall.SplitInstallManagerFactory
-dontwarn com.google.android.play.core.splitinstall.SplitInstallRequest$Builder
-dontwarn com.google.android.play.core.splitinstall.SplitInstallRequest
-dontwarn com.google.android.play.core.splitinstall.SplitInstallSessionState
-dontwarn com.google.android.play.core.splitinstall.SplitInstallStateUpdatedListener
-dontwarn com.google.android.play.core.tasks.OnFailureListener
-dontwarn com.google.android.play.core.tasks.OnSuccessListener
-dontwarn com.google.android.play.core.tasks.Task

# ==============================================================================
# Keep native methods
# ==============================================================================
-keepclasseswithmembernames class * {
    native <methods>;
}

# ==============================================================================
# Keep reflection and serialization
# ==============================================================================
-keepclassmembers class * implements java.io.Serializable {
    static final long serialVersionUID;
    private static final java.io.ObjectStreamField[] serialPersistentFields;
    private void writeObject(java.io.ObjectOutputStream);
    private void readObject(java.io.ObjectInputStream);
    java.lang.Object writeReplace();
    java.lang.Object readResolve();
}

# Keep annotations
-keepattributes *Annotation*, EnclosingMethod, InnerClasses, Signature

# ==============================================================================
# WebView and JS Interface (if used)
# ==============================================================================
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}

# ==============================================================================
# Kotlin Coroutines
# ==============================================================================
-dontwarn kotlinx.coroutines.**
-keep class kotlinx.coroutines.** { *; }

# ==============================================================================
# Material3 and Edge-to-Edge
# ==============================================================================
-keep class com.google.android.material.** { *; }
-dontwarn com.google.android.material.**
