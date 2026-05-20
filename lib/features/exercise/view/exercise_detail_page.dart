import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/features/exercise/data/models/exercise.dart';
import 'package:jia/features/exercise/view/widgets/muscle_map.dart';

/// 锻炼详情页
class ExerciseDetailPage extends StatefulWidget {
  /// 构造函数
  const ExerciseDetailPage({required this.exercise, super.key});

  /// 锻炼数据
  final Exercise exercise;

  @override
  State<ExerciseDetailPage> createState() => _ExerciseDetailPageState();
}

class _ExerciseDetailPageState extends State<ExerciseDetailPage> {
  late final PageController _pageController;
  int _currentPage = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();

    // 如果有两张及以上图片，开启自动轮播
    final imageCount = widget.exercise.images?.length ?? 0;
    if (imageCount > 1) {
      _startAutoPlay();
    }
  }

  void _startAutoPlay() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (_pageController.hasClients) {
        final imageCount = widget.exercise.images?.length ?? 0;
        final nextPage = (_currentPage + 1) % imageCount;
        unawaited(
          _pageController.animateToPage(
            nextPage,
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOut,
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(context),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(context),
                  const SizedBox(height: 24),
                  _buildInfoGrid(context),
                  const SizedBox(height: 24),
                  _buildSectionTitle('动作说明'),
                  const SizedBox(height: 12),
                  _buildInstructions(),
                  const SizedBox(height: 24),
                  if (widget.exercise.primaryMuscles?.isNotEmpty ?? false) ...[
                    MuscleMap(
                      primaryMuscles: widget.exercise.primaryMuscles ?? [],
                      secondaryMuscles: widget.exercise.secondaryMuscles ?? [],
                    ),
                    const SizedBox(height: 16),
                    _buildSectionTitle('涉及肌肉'),
                    const SizedBox(height: 12),
                    _buildTags(context, widget.exercise.primaryMuscles!),
                    const SizedBox(height: 24),
                  ],
                  if (widget.exercise.equipment?.isNotEmpty ?? false) ...[
                    _buildSectionTitle('所需器械'),
                    const SizedBox(height: 12),
                    _buildTags(
                      context,
                      widget.exercise.equipment!
                          .split(',')
                          .map((e) => e.trim())
                          .toList(),
                    ),
                    const SizedBox(height: 24),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('功能开发中：记录此次锻炼')),
          );
        },
        icon: const Icon(Icons.add_task),
        label: const Text('记录锻炼'),
      ),
    );
  }

  Widget _buildSliverAppBar(BuildContext context) {
    final images = widget.exercise.images ?? [];

    return SliverAppBar(
      expandedHeight: 250,
      pinned: true,
      backgroundColor: Theme.of(context).colorScheme.primary,
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          widget.exercise.nameZh,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            shadows: [Shadow(color: Colors.black45, blurRadius: 4)],
          ),
        ),
        background: Stack(
          fit: StackFit.expand,
          children: [
            if (images.isNotEmpty)
              NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  if (notification is ScrollStartNotification) {
                    _timer?.cancel();
                  } else if (notification is ScrollEndNotification) {
                    _startAutoPlay();
                  }
                  return false;
                },
                child: PageView.builder(
                  controller: _pageController,
                  physics: const BouncingScrollPhysics(),
                  onPageChanged: (index) {
                    setState(() {
                      _currentPage = index;
                    });
                  },
                  itemCount: images.length,
                  itemBuilder: (context, index) {
                    return CachedNetworkImage(
                      imageUrl: _getImageUrl(images[index]),
                      fit: BoxFit.cover,
                      placeholder: (context, url) => const ColoredBox(
                        color: Color(0xFFEEEEEE),
                      ),
                      errorWidget: (context, url, error) => ColoredBox(
                        color: Colors.teal.shade100,
                        child: const Icon(
                          Icons.broken_image,
                          size: 64,
                          color: Colors.white54,
                        ),
                      ),
                    );
                  },
                ),
              )
            else
              ColoredBox(
                color: Colors.teal.shade200,
                child: const Icon(
                  Icons.fitness_center,
                  size: 80,
                  color: Colors.white54,
                ),
              ),
            // 指示器 - 置于 PageView 之上但忽略点击
            if (images.length > 1)
              IgnorePointer(
                child: Positioned(
                  bottom: 48,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(images.length, (index) {
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 6,
                        width: _currentPage == index ? 20 : 6,
                        decoration: BoxDecoration(
                          color: _currentPage == index
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      );
                    }),
                  ),
                ),
              ),
            // 渐变阴影 - 置于最顶层但忽略点击
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black54],
                    stops: [0.6, 1.0],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            widget.exercise.category,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(width: 12),
        _buildDifficultyStars(_getDifficultyLevel(widget.exercise.difficulty)),
      ],
    );
  }

  Widget _buildDifficultyStars(int level) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        return Icon(
          index < level ? Icons.star : Icons.star_border,
          size: 18,
          color: Colors.amber,
        );
      }),
    );
  }

  int _getDifficultyLevel(String? difficulty) {
    if (difficulty == null) return 3;
    final lower = difficulty.toLowerCase();
    if (lower.contains('beginner') || lower.contains('novice')) return 1;
    if (lower.contains('intermediate')) return 3;
    if (lower.contains('expert') || lower.contains('advanced')) return 5;
    return 3;
  }

  Widget _buildInfoGrid(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildInfoItem(
            'MET',
            '${widget.exercise.metValue ?? '--'}',
            Icons.local_fire_department,
          ),
          _buildInfoItem('难度', widget.exercise.difficulty ?? '一般', Icons.speed),
          _buildInfoItem('类型', widget.exercise.category, Icons.category),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 24, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(color: Colors.grey[600], fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }

  Widget _buildInstructions() {
    if (widget.exercise.instructions == null ||
        widget.exercise.instructions!.isEmpty) {
      return Text('暂无说明', style: TextStyle(color: Colors.grey[600]));
    }
    // instructions is List<String>
    final text = widget.exercise.instructions!.join('\n\n');
    return Text(
      text,
      style: const TextStyle(fontSize: 15, height: 1.6, color: Colors.black87),
    );
  }

  Widget _buildTags(BuildContext context, List<String> tags) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: tags.map((tag) {
        return Chip(
          label: Text(tag),
          backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
          labelStyle: TextStyle(
            color: Theme.of(context).colorScheme.onSecondaryContainer,
            fontSize: 13,
          ),
          side: BorderSide.none,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 4),
        );
      }).toList(),
    );
  }

  String _getImageUrl(String path) {
    if (path.startsWith('http')) return path;
    return '${ApiEndpoints.exerciseImagePrefix}$path';
  }
}
