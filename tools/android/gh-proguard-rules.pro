# Godot motoru ve eklentiler Java'ya JNI/yansıma ile erişir: bu paketler ayıklanmaz.
-keep class org.godotengine.** { *; }
-keep class com.godot.** { *; }
-keep class com.jacobibanez.** { *; }
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod
-dontwarn **
