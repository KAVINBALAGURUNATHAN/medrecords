import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/widgets/app_search_bar.dart';
import '../../../core/widgets/states.dart';
import '../../documents/domain/document_query.dart';
import '../../documents/domain/medical_document.dart';
import '../../documents/presentation/document_details_screen.dart';
import '../../documents/presentation/widgets/document_card.dart';

/// Searches through [DocumentSearch], so a smarter engine can be swapped in
/// later without changing this screen.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const _debounce = Duration(milliseconds: 250);

  final _controller = TextEditingController();
  Timer? _timer;
  bool _pending = false;
  String _text = '';
  Stream<List<MedicalDocument>>? _results;

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _timer?.cancel();
    if (value.trim().isEmpty) {
      setState(() {
        _pending = false;
        _text = '';
        _results = null;
      });
      return;
    }
    setState(() => _pending = true);
    _timer = Timer(_debounce, () => _run(value.trim()));
  }

  void _run(String text) {
    if (!mounted) return;
    setState(() {
      _pending = false;
      _text = text;
      _results = AppScope.of(context).search.search(DocumentQuery(text: text));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: AppSearchBar(
              controller: _controller,
              onChanged: _onChanged,
              autofocus: true,
            ),
          ),
          SizedBox(
            height: 3,
            child: _pending ? const LinearProgressIndicator() : null,
          ),
          Expanded(child: _buildResults()),
        ],
      ),
    );
  }

  Widget _buildResults() {
    if (_results == null) {
      return const EmptyState(
        icon: Icons.manage_search,
        title: 'Search your records',
        message: 'Search by title, document type, doctor or hospital.',
      );
    }
    return StreamBuilder<List<MedicalDocument>>(
      stream: _results,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          AppLogger.error('search', snapshot.error!);
          return ErrorState(
            message: 'Unable to search right now.',
            onRetry: () => _run(_text),
          );
        }
        final results = snapshot.data;
        if (results == null) return const LoadingState(message: 'Searching…');
        if (results.isEmpty) {
          return EmptyState(
            icon: Icons.search_off,
            title: 'No matching records',
            message: 'Nothing matches “$_text”. Try a different word or check the spelling.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          itemCount: results.length + 1,
          separatorBuilder: (_, i) => SizedBox(height: i == 0 ? 4 : 12),
          itemBuilder: (context, i) {
            if (i == 0) {
              return Semantics(
                liveRegion: true,
                child: Text(
                  results.length == 1 ? '1 record found' : '${results.length} records found',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              );
            }
            final doc = results[i - 1];
            return DocumentCard(
              document: doc,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => DocumentDetailsScreen(document: doc),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
