# Keep runtime annotations used by Android and library reflection.
-keepattributes RuntimeVisibleAnnotations,RuntimeInvisibleAnnotations,AnnotationDefault,Signature,InnerClasses,EnclosingMethod

# Preserve line information for readable crash reports while hiding source names.
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile

# Respect explicit keep annotations from AndroidX and dependencies.
-keep class androidx.annotation.Keep
-keep @androidx.annotation.Keep class * { *; }
-keepclasseswithmembers class * {
    @androidx.annotation.Keep <methods>;
}
-keepclasseswithmembers class * {
    @androidx.annotation.Keep <fields>;
}
-keepclasseswithmembers class * {
    @androidx.annotation.Keep <init>(...);
}

# Flutter plugins use generated registrants and library-provided consumer rules.
# Avoid broad package-wide keeps so R8 can shrink and rename unused code.

# Remove Android log calls from release code.
-assumenosideeffects class android.util.Log {
    public static *** d(...);
    public static *** v(...);
    public static *** i(...);
}
