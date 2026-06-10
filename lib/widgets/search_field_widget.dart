import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SearchFieldWidget extends StatefulWidget {
  final List<BoxShadow>? boxShadow;
  final String hintText;
  final TextEditingController? controller;
  final Function(String)? onChanged;
  final Function(String)? onSubmitted;
  final VoidCallback? onClear;
  final Color backgroundColor;
  final Color hintTextColor;
  final Color iconColor;
  final Color? borderColor;
  final Color? cursorColor;
  final double borderRadius;
  final EdgeInsets padding;
  final TextCapitalization textCapitalization;
  final bool forceUpperCase;
  final double? iconSize;
  final double? hintFontSize;
  final double? textFontSize;
  final TextInputAction? textInputAction;
  final FocusNode? focusNode;

  const SearchFieldWidget({
    super.key,
    this.hintText = 'Search Table',
    this.controller,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.backgroundColor = const Color(0xFFF3F4F6),
    this.hintTextColor = const Color(0xFF9CA3AF),
    this.iconColor = const Color(0xFF6B7280),
    this.borderColor,
    this.cursorColor,
    this.borderRadius = 12,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    this.boxShadow,
    this.textCapitalization = TextCapitalization.none,
    this.forceUpperCase = true,
    this.iconSize,
    this.hintFontSize,
    this.textFontSize,
    this.textInputAction,
    this.focusNode,
  });

  @override
  State<SearchFieldWidget> createState() => _SearchFieldWidgetState();
}

class _SearchFieldWidgetState extends State<SearchFieldWidget> {
  late TextEditingController _controller;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    _controller.addListener(_updateTextState);
  }

  @override
  void dispose() {
    if (widget.controller == null) {
      _controller.dispose();
    } else {
      _controller.removeListener(_updateTextState);
    }
    super.dispose();
  }

  void _updateTextState() {
    setState(() {
      _hasText = _controller.text.isNotEmpty;
    });
  }

  void _clearSearch() {
    _controller.clear();
    widget.onClear?.call();
    _updateTextState();
  }

  @override
  Widget build(BuildContext context) {
    var width = MediaQuery.of(context).size.width;
    var height = MediaQuery.of(context).size.height;
    return Container(
      decoration: BoxDecoration(
        color: widget.backgroundColor,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        boxShadow: widget.boxShadow,
        border: widget.borderColor != null
            ? Border.all(color: widget.borderColor!, width: 1)
            : Border.all(color: AppColors.lightGrey, width: 1),
      ),
      padding: widget.padding,
      child: Center(
        child: TextField(
          controller: _controller,
          focusNode: widget.focusNode,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        cursorColor: widget.cursorColor,
        textInputAction: widget.textInputAction ?? TextInputAction.search,
        textCapitalization:
            widget.forceUpperCase ? TextCapitalization.characters : widget.textCapitalization,
        inputFormatters: widget.forceUpperCase
            ? [
                TextInputFormatter.withFunction((oldValue, newValue) {
                  final upper = newValue.text.toUpperCase();
                  if (upper == newValue.text) return newValue;
                  return TextEditingValue(
                    text: upper,
                    selection: newValue.selection,
                    composing: TextRange.empty,
                  );
                }),
              ]
            : null,
        decoration: InputDecoration(
          hintText: widget.hintText,
          hintStyle: TextStyle(
            color: widget.hintTextColor,
            fontSize: widget.hintFontSize ?? 14,
            fontWeight: FontWeight.w400,
            height: 1.0,
          ),
          border: InputBorder.none,
          isDense: true,
          contentPadding: EdgeInsets.only(top: 4),
          prefixIcon: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Image.asset(AppAssets.search, width: widget.iconSize ?? width * 0.05),
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 0,
            minHeight: 0,
          ),
          suffixIcon: _hasText
              ? GestureDetector(
                  onTap: _clearSearch,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Icon(Icons.close, color: widget.iconColor, size: widget.iconSize ?? 20),
                  ),
                )
              : null,
          suffixIconConstraints: const BoxConstraints(
            minWidth: 0,
            minHeight: 0,
          ),
        ),
        style: TextStyle(
          fontSize: widget.textFontSize ?? 14,
          fontWeight: FontWeight.w400,
          color: Colors.black87,
          height: 1.0,
        ),
        ),
      ),
    );
  }
}

// Usage Example:
class SearchFieldExample extends StatefulWidget {
  const SearchFieldExample({super.key});

  @override
  State<SearchFieldExample> createState() => _SearchFieldExampleState();
}

class _SearchFieldExampleState extends State<SearchFieldExample> {
  TextEditingController searchController = TextEditingController();

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var width = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Search Field Example'),
        backgroundColor: Colors.blue,
      ),
      body: Padding(
        padding: EdgeInsets.all(width * 0.05),
        child: Column(
          children: [
            // Basic Search Field
            SearchFieldWidget(
              hintText: 'Search Table',
              controller: searchController,
              onChanged: (value) {
                print('Search text: $value');
              },
              onClear: () {
                print('Search cleared');
              },
            ),
            SizedBox(height: width * 0.05),

            // Custom Styled Search Field
            SearchFieldWidget(
              hintText: 'Search Products',
              backgroundColor: const Color(0xFFE3F2FD),
              hintTextColor: const Color(0xFF1976D2),
              iconColor: const Color(0xFF1976D2),
              borderRadius: 16,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              onChanged: (value) {
                print('Products: $value');
              },
            ),
            SizedBox(height: width * 0.05),

            // Search Results
            Expanded(
              child: searchController.text.isEmpty
                  ? Center(
                      child: Text(
                        'Start typing to search',
                        style: TextStyle(color: Colors.grey[400], fontSize: 16),
                      ),
                    )
                  : Center(
                      child: Text(
                        'Search results for: ${searchController.text}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
