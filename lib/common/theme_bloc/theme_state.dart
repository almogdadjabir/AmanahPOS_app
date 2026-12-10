part of 'theme_bloc.dart';

class ThemeState extends Equatable {
  final ScreenMode? mode;
  final bool isDarkTheme;
  final bool isBigFontSize;
  final bool isLoaded;
  final bool animationsEnabled;

  const ThemeState({
    this.mode = ScreenMode.light,
    this.isDarkTheme = false,
    this.isBigFontSize = false,
    this.isLoaded = false,
    this.animationsEnabled = true,
  });

  factory ThemeState.initial() {
    return const ThemeState(
      mode: ScreenMode.light,
      isDarkTheme: false,
      isBigFontSize: false,
      isLoaded: false,
      animationsEnabled: true,
    );
  }

  ThemeState copyWith({
    ScreenMode? mode,
    bool? isDarkTheme,
    bool? isBigFontSize,
    bool? isLoaded,
    bool? animationsEnabled,
  }) {
    return ThemeState(
      mode: mode ?? this.mode,
      isDarkTheme: isDarkTheme ?? this.isDarkTheme,
      isBigFontSize: isBigFontSize ?? this.isBigFontSize,
      isLoaded: isLoaded ?? this.isLoaded,
      animationsEnabled: animationsEnabled ?? this.animationsEnabled,
    );
  }

  @override
  List<Object?> get props => [
    mode,
    isDarkTheme,
    isBigFontSize,
    isLoaded,
    animationsEnabled,
  ];
}
