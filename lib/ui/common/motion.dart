/// Master switch for looping UI animation (creature bobbing, wandering,
/// the breathing void). Widget tests set this to false so repeating
/// AnimationControllers and timers never start — otherwise pumpAndSettle
/// would hang forever.
bool uiAnimationsEnabled = true;
