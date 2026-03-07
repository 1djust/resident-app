import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../widgets/loading/skeleton_loader.dart';
import '../../../../widgets/feedback/empty_state.dart';

class SurveysScreen extends StatefulWidget {
  const SurveysScreen({super.key});

  @override
  State<SurveysScreen> createState() => _SurveysScreenState();
}

class _SurveysScreenState extends State<SurveysScreen> {
  List<Map<String, dynamic>> _surveys = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSurveys();
  }

  Future<void> _loadSurveys() async {
    setState(() => _isLoading = true);

    try {
      // TODO: Replace with actual Supabase query
      await Future.delayed(const Duration(seconds: 1));

      setState(() {
        _surveys = [
          {
            'id': '1',
            'title': 'Amenity Usage Feedback',
            'description': 'Help us improve our facilities',
            'status': 'active',
            'responses': 87,
            'total_recipients': 200,
            'created_date': '2024-02-01',
            'end_date': '2024-02-28',
          },
          {
            'id': '2',
            'title': 'Security Satisfaction Survey',
            'description': 'Rate your experience with our security services',
            'status': 'active',
            'responses': 134,
            'total_recipients': 200,
            'created_date': '2024-01-15',
            'end_date': '2024-02-15',
          },
          {
            'id': '3',
            'title': 'Parking Space Allocation',
            'description': 'Feedback on current parking arrangements',
            'status': 'completed',
            'responses': 156,
            'total_recipients': 200,
            'created_date': '2024-01-01',
            'end_date': '2024-01-31',
          },
        ];
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading surveys: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _showSurveyBuilder() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const SurveyBuilderScreen()),
    ).then((result) {
      if (result == true) {
        _loadSurveys();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = _surveys.where((s) => s['status'] == 'active').length;
    final completedCount = _surveys
        .where((s) => s['status'] == 'completed')
        .length;
    final avgResponseRate = _calculateAvgResponseRate();

    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Surveys'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showSurveyBuilder,
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Create Survey'),
      ),
      body: Column(
        children: [
          // Stats Bar
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  'Total',
                  _surveys.length.toString(),
                  AppColors.adminPrimary,
                ),
                _buildStatItem(
                  'Active',
                  activeCount.toString(),
                  AppColors.success,
                ),
                _buildStatItem(
                  'Completed',
                  completedCount.toString(),
                  context.colorScheme.onSurfaceVariant,
                ),
                _buildStatItem(
                  'Avg Response',
                  '$avgResponseRate%',
                  AppColors.info,
                ),
              ],
            ),
          ),

          // Surveys List
          Expanded(
            child: _isLoading
                ? const SkeletonListScreen(cardCount: 3, statCount: 0)
                : _surveys.isEmpty
                ? EmptyStateWidget.surveys(onAdd: _showSurveyBuilder)
                : RefreshIndicator(
                    onRefresh: _loadSurveys,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      itemCount: _surveys.length,
                      itemBuilder: (context, index) {
                        final survey = _surveys[index];
                        return _buildSurveyCard(survey);
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: AppTypography.titleLarge.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            color: context.colorScheme.onSurfaceVariant,
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  Widget _buildSurveyCard(Map<String, dynamic> survey) {
    final status = survey['status'] as String;
    final responseRate =
        ((survey['responses'] / survey['total_recipients']) * 100).toInt();

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title and Status
            Row(
              children: [
                Expanded(
                  child: Text(
                    survey['title'],
                    style: AppTypography.titleMedium.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: status == 'active'
                        ? AppColors.success.withValues(alpha: 0.1)
                        : context.colorScheme.onSurfaceVariant.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: AppTypography.labelSmall.copyWith(
                      color: status == 'active'
                          ? AppColors.success
                          : context.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.xs),

            // Description
            Text(
              survey['description'],
              style: AppTypography.bodySmall.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),

            const SizedBox(height: AppSpacing.sm),

            // Date Range
            Row(
              children: [
                Icon(
                  Icons.calendar_today,
                  size: 14,
                  color: context.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xxxs),
                Text(
                  '${survey['created_date']} - ${survey['end_date']}',
                  style: AppTypography.labelSmall.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.sm),

            // Response Progress
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Responses: ${survey['responses']} / ${survey['total_recipients']}',
                      style: AppTypography.labelSmall.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '$responseRate%',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.adminPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: LinearProgressIndicator(
                    value: responseRate / 100,
                    backgroundColor: context.theme.scaffoldBackgroundColor,
                    color: AppColors.adminPrimary,
                    minHeight: 6,
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.sm),

            // Action Buttons
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                TextButton.icon(
                  onPressed: () {
                    // TODO: View results
                  },
                  icon: const Icon(Icons.bar_chart, size: 16),
                  label: const Text('View Results'),
                ),
                if (status == 'active')
                  TextButton.icon(
                    onPressed: () {
                      // TODO: Share survey
                    },
                    icon: const Icon(Icons.share, size: 16),
                    label: const Text('Share'),
                  ),
                TextButton.icon(
                  onPressed: () {
                    // TODO: Export data
                  },
                  icon: const Icon(Icons.download, size: 16),
                  label: const Text('Export'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  int _calculateAvgResponseRate() {
    if (_surveys.isEmpty) return 0;

    double totalRate = 0;
    for (final survey in _surveys) {
      final rate = (survey['responses'] / survey['total_recipients']) * 100;
      totalRate += rate;
    }

    return (totalRate / _surveys.length).round();
  }
}

class SurveyBuilderScreen extends StatefulWidget {
  const SurveyBuilderScreen({super.key});

  @override
  State<SurveyBuilderScreen> createState() => _SurveyBuilderScreenState();
}

class _SurveyBuilderScreenState extends State<SurveyBuilderScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final List<Map<String, dynamic>> _questions = [];

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _addQuestion(String type) {
    setState(() {
      _questions.add({
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'type': type,
        'question': '',
        'options': type == 'multiple_choice' ? ['Option 1', 'Option 2'] : null,
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Survey Builder'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
        actions: [
          TextButton(
            onPressed: () {
              // TODO: Preview survey
            },
            child: const Text('PREVIEW', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Survey Details
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Column(
                  children: [
                    TextField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'Survey Title',
                        hintText: 'Enter survey title',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        hintText: 'Enter survey description',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: AppSpacing.md),

            // Add Question Section
            Text(
              'Questions',
              style: AppTypography.titleMedium.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Add Question Type:',
                      style: AppTypography.labelMedium.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _addQuestion('multiple_choice'),
                          icon: const Icon(
                            Icons.radio_button_checked,
                            size: 16,
                          ),
                          label: const Text('Multiple Choice'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _addQuestion('rating'),
                          icon: const Icon(Icons.star, size: 16),
                          label: const Text('Rating Scale'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _addQuestion('text'),
                          icon: const Icon(Icons.text_fields, size: 16),
                          label: const Text('Text Input'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _addQuestion('yes_no'),
                          icon: const Icon(Icons.check_box, size: 16),
                          label: const Text('Yes/No'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: AppSpacing.md),

            // Questions List
            if (_questions.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Text(
                    'No questions added yet',
                    style: AppTypography.bodyMedium.copyWith(
                      color: context.colorScheme.outline,
                    ),
                  ),
                ),
              )
            else
              ..._questions.asMap().entries.map((entry) {
                final index = entry.key;
                final question = entry.value;
                return _buildQuestionCard(index, question);
              }),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: () {
            // TODO: Create survey
            Navigator.pop(context, true);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Survey created!'),
                backgroundColor: AppColors.success,
              ),
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.adminPrimary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          ),
          child: const Text('Create Survey'),
        ),
      ),
    );
  }

  Widget _buildQuestionCard(int index, Map<String, dynamic> question) {
    final type = question['type'] as String;

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Question Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.adminPrimary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    'Q${index + 1}',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.adminPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    _getQuestionTypeLabel(type),
                    style: AppTypography.labelMedium.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, size: 20),
                  color: AppColors.error,
                  onPressed: () {
                    setState(() => _questions.removeAt(index));
                  },
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.sm),

            // Question Text Field
            TextField(
              decoration: const InputDecoration(
                labelText: 'Question',
                hintText: 'Enter your question',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                question['question'] = value;
              },
            ),

            // Options for Multiple Choice
            if (type == 'multiple_choice') ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Options:',
                style: AppTypography.labelSmall.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              ...((question['options'] as List<String>).asMap().entries.map((
                e,
              ) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          decoration: InputDecoration(
                            labelText: 'Option ${e.key + 1}',
                            border: const OutlineInputBorder(),
                            isDense: true,
                          ),
                          controller: TextEditingController(text: e.value),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 16),
                        onPressed: () {
                          setState(() {
                            (question['options'] as List<String>).removeAt(
                              e.key,
                            );
                          });
                        },
                      ),
                    ],
                  ),
                );
              }).toList()),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    (question['options'] as List<String>).add('New Option');
                  });
                },
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add Option'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _getQuestionTypeLabel(String type) {
    switch (type) {
      case 'multiple_choice':
        return 'Multiple Choice';
      case 'rating':
        return 'Rating Scale (1-5)';
      case 'text':
        return 'Text Input';
      case 'yes_no':
        return 'Yes/No';
      default:
        return type;
    }
  }
}
