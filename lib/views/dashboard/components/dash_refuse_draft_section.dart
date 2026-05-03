
import 'package:flutter/material.dart';

import '../../../data/database/entities/refuse_survey_entity.dart';
import '../../../utilities/_utils.dart';
import '../../widgets/_widget.dart';

class DashRefuseDraftSection extends StatefulWidget {
  const DashRefuseDraftSection({
    super.key,
    required this.refuseForms,
    required this.isRefuseFormsLoading,
    required this.syncingRefuseDraftId,
    required this.onLoadRefuseForms,
    required this.onSyncRefuseDraft,
    required this.onViewRefuseDraft,
    required this.onConfirmDeleteRefuseForm,
  });

  final List<RefuseSurvey> refuseForms;
  final bool isRefuseFormsLoading;
  final int? syncingRefuseDraftId;
  final VoidCallback onLoadRefuseForms;
  final ValueChanged<RefuseSurvey> onSyncRefuseDraft;
  final ValueChanged<RefuseSurvey> onViewRefuseDraft;
  final ValueChanged<RefuseSurvey> onConfirmDeleteRefuseForm;

  @override
  State<DashRefuseDraftSection> createState() => _DashRefuseDraftSectionState();
}

class _DashRefuseDraftSectionState extends State<DashRefuseDraftSection> {
  static const int _pageSize = 10;

  int _currentPage = 0;

  int get _totalPages {
    final int pages = (widget.refuseForms.length / _pageSize).ceil();
    return pages == 0 ? 1 : pages;
  }

  List<RefuseSurvey> get _visibleRefuseForms {
    final int start = _currentPage * _pageSize;
    final int end = start + _pageSize > widget.refuseForms.length
        ? widget.refuseForms.length
        : start + _pageSize;
    return widget.refuseForms.sublist(start, end);
  }

  bool get _showPagination => widget.refuseForms.length > _pageSize;

  @override
  void didUpdateWidget(covariant DashRefuseDraftSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    final int lastPage = _totalPages - 1;
    if (_currentPage > lastPage) {
      _currentPage = lastPage;
    }
  }

  void _goToPreviousPage() {
    if (_currentPage == 0) return;
    setState(() {
      _currentPage--;
    });
  }

  void _goToNextPage() {
    if (_currentPage >= _totalPages - 1) return;
    setState(() {
      _currentPage++;
    });
  }

  @override
  Widget build(BuildContext context) {
    const double refuseDraftHeadingHeight = 40;
    final Widget refuseDraftTable = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowHeight: refuseDraftHeadingHeight,
        dataRowMinHeight: 42,
        dataRowMaxHeight: 54,
        headingTextStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Colors.grey.shade800,
        ),
        columns: const [
          DataColumn(label: CustomText(title: 'NO')),
          DataColumn(label: CustomText(title: 'CREATED AT')),
          DataColumn(label: CustomText(title: 'SYNC')),
          DataColumn(label: CustomText(title: 'VIEW')),
          DataColumn(label: CustomText(title: 'DELETE')),
        ],
        rows: _visibleRefuseForms.asMap().entries.map((entry) {
          final index = entry.key;
          final form = entry.value;
          final parsed = parseDateByString(form.createdAt);
          final createdAt = parsed == null
              ? form.createdAt.trim()
              : formatDateWithTime(parsed);
          final int rowNumber = (_currentPage * _pageSize) + index + 1;
          return DataRow(
            cells: [
              DataCell(
                CustomText(
                  title: '$rowNumber',
                  fontSize: 12,
                ),
              ),
              DataCell(
                CustomText(
                  title: createdAt.isEmpty ? '-' : createdAt,
                  fontSize: 12,
                ),
              ),
              DataCell(
                widget.syncingRefuseDraftId == form.id
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : IconButton(
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (BuildContext dialogContext) {
                              return AlertDialog(
                                title: const Text('Confirm Sync'),
                                content: const Text(
                                    'Are you sure you want to sync this draft?'),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(dialogContext).pop(),
                                    child: const Text('Cancel'),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      Navigator.of(dialogContext).pop();
                                      widget.onSyncRefuseDraft(form);
                                    },
                                    child: const Text('Sync'),
                                  ),
                                ],
                              );
                            },
                          );
                        },
                        icon: const Icon(Icons.sync_rounded, size: 18),
                        tooltip: 'Sync refuse draft',
                      ),
              ),
              DataCell(
                IconButton(
                  onPressed: () => widget.onViewRefuseDraft(form),
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  tooltip: 'View refuse draft',
                ),
              ),
              DataCell(
                IconButton(
                  onPressed: () => widget.onConfirmDeleteRefuseForm(form),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: Colors.red,
                  ),
                  tooltip: 'Delete refuse draft',
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blueGrey.shade50, Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.history_rounded,
                size: 18,
                color: primaryColor,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: CustomText(
                  title:
                      'Saved Unable to Interview Drafts (${widget.refuseForms.length})',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  textColor: Colors.black,
                ),
              ),
              CustomText(
                title: 'REFRESH',
                textColor: Colors.blue,
                onTap: widget.isRefuseFormsLoading
                    ? null
                    : widget.onLoadRefuseForms,
              ),
            ],
          ),
          CustomText(
            title: 'Locally saved draft timestamps',
            fontSize: 12,
            textColor: Colors.grey.shade700,
            margin: const EdgeInsets.only(top: 1, bottom: 8),
          ),
          if (widget.isRefuseFormsLoading)
            LoadingCircularProgress()
          else if (widget.refuseForms.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: CustomText(
                title: 'No saved drafts yet.',
                fontSize: 12,
                textColor: Colors.grey.shade700,
                fontWeight: FontWeight.w500,
                textAlign: TextAlign.center,
              ),
            )
          else
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: refuseDraftTable,
            ),
          if (_showPagination)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    onPressed: _currentPage == 0 ? null : _goToPreviousPage,
                    icon: const Icon(Icons.chevron_left_rounded),
                    tooltip: 'Previous page',
                  ),
                  CustomText(
                    title: 'Page ${_currentPage + 1} of $_totalPages',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    textColor: Colors.grey.shade700,
                  ),
                  IconButton(
                    onPressed: _currentPage >= _totalPages - 1
                        ? null
                        : _goToNextPage,
                    icon: const Icon(Icons.chevron_right_rounded),
                    tooltip: 'Next page',
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
