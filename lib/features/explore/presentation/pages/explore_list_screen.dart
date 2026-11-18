import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/services/system/connectivity_service.dart';
import 'package:cinemuse_app/shared/widgets/offline_placeholder.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../widgets/explore_more_filters_sheet.dart';
import '../widgets/explore_list_header.dart';
import '../widgets/explore_results_view.dart';

/// The list a wall button opens, over Explore: Back returns to the wall.
class ExploreListScreen extends ConsumerStatefulWidget {
  /// Opens More filters at once (the wall's More filters button).
  final bool showMoreFiltersOnOpen;

  const ExploreListScreen({super.key, this.showMoreFiltersOnOpen = false});

  @override
  ConsumerState<ExploreListScreen> createState() => _ExploreListScreenState();
}

class _ExploreListScreenState extends ConsumerState<ExploreListScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    if (widget.showMoreFiltersOnOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showExploreMoreFiltersSheet(context).ignore();
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final connectivity = ref.watch(connectivityProvider);
    if (connectivity.value == ConnectivityResult.none) {
      return OfflinePlaceholder(
        onRetry: () => ref.invalidate(connectivityProvider),
      );
    }
    return Scaffold(
      backgroundColor: AppTheme.primary,
      body: ExploreResultsView(
        controller: _scrollController,
        header: const ExploreListHeader(),
      ),
    );
  }
}
