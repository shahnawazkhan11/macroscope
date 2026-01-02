import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/gemini_service.dart';

/// Scanner state
class ScannerState {
  final bool isAnalyzing;
  final String? error;
  final Map<String, dynamic>? lastResult;

  const ScannerState({
    this.isAnalyzing = false,
    this.error,
    this.lastResult,
  });

  ScannerState copyWith({
    bool? isAnalyzing,
    String? error,
    Map<String, dynamic>? lastResult,
  }) {
    return ScannerState(
      isAnalyzing: isAnalyzing ?? this.isAnalyzing,
      error: error,
      lastResult: lastResult ?? this.lastResult,
    );
  }
}

/// Scanner controller for managing image analysis
class ScannerController extends StateNotifier<ScannerState> {
  ScannerController() : super(const ScannerState());

  /// Analyze an image using Gemini
  Future<Map<String, dynamic>?> analyzeImage(File imageFile) async {
    state = state.copyWith(isAnalyzing: true, error: null);

    try {
      final result = await GeminiService.analyzeFoodLabel(imageFile);

      if (result != null) {
        state = state.copyWith(
          isAnalyzing: false,
          lastResult: result,
        );
        return result;
      } else {
        state = state.copyWith(
          isAnalyzing: false,
          error: 'Failed to analyze image. Please try again.',
        );
        return null;
      }
    } catch (e) {
      state = state.copyWith(
        isAnalyzing: false,
        error: 'Error: $e',
      );
      return null;
    }
  }

  /// Clear the last result
  void clearResult() {
    state = state.copyWith(lastResult: null, error: null);
  }
}

/// Provider for scanner controller
final scannerControllerProvider =
    StateNotifierProvider<ScannerController, ScannerState>((ref) {
  return ScannerController();
});
