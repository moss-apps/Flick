/// Background treatments for the immersive full player.
enum ImmersiveBackgroundStyle { colorGradient, blurGradient, fluid }

extension ImmersiveBackgroundStyleX on ImmersiveBackgroundStyle {
  String get storageValue {
    switch (this) {
      case ImmersiveBackgroundStyle.colorGradient:
        return 'color_gradient';
      case ImmersiveBackgroundStyle.blurGradient:
        return 'blur_gradient';
      case ImmersiveBackgroundStyle.fluid:
        return 'fluid';
    }
  }

  static ImmersiveBackgroundStyle fromStorageValue(String? value) {
    switch (value) {
      case 'blur_gradient':
        return ImmersiveBackgroundStyle.blurGradient;
      case 'fluid':
        return ImmersiveBackgroundStyle.fluid;
      case 'color_gradient':
      default:
        return ImmersiveBackgroundStyle.colorGradient;
    }
  }
}
