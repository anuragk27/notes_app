// ============================================================
// lib/screens/note_editor_page.dart
// Second screen: create a new note or edit an existing one.
// ============================================================

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../models/note.dart';
import '../theme/app_theme.dart';

class NoteEditorPage extends StatefulWidget {
  final Note note;
  final bool isNew; // true = creating, false = editing

  const NoteEditorPage({super.key, required this.note, required this.isNew});

  @override
  State<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _ChecklistEntry {
  final TextEditingController controller;
  final FocusNode focusNode;
  bool isChecked;

  _ChecklistEntry({String text = '', this.isChecked = false})
      : controller = TextEditingController(text: text),
        focusNode = FocusNode();

  void dispose() {
    controller.dispose();
    focusNode.dispose();
  }
}

class _NoteEditorPageState extends State<NoteEditorPage> {
  static const List<int?> _noteColors = [
    null,
    0xFFFAAFA8, // Coral
    0xFFF39F76, // Peach
    0xFFFFF8B8, // Sand
    0xFFE2F6D3, // Mint
    0xFFB4DDD3, // Sage
    0xFFD4E4ED, // Fog
    0xFFAECCDC, // Storm
    0xFFD3BFDB, // Dusk
    0xFFF6E2DD, // Blossom
    0xFFE9E3D4, // Clay
    0xFFEFEFF1, // Chalk
  ];

  late final TextEditingController titleController;
  late final TextEditingController bodyController;
  final ImagePicker _picker = ImagePicker();

  List<String> _imagePaths = [];
  bool _isChecklistMode = false;
  final List<_ChecklistEntry> _checklistEntries = [];
  int? _colorValue;
  bool _isBold = false;
  bool _isItalic = false;
  bool _isUnderlined = false;
  String _textStyleType = 'body';
  bool _showFormattingBar = false;

  @override
  void initState() {
    super.initState();
    titleController = TextEditingController(text: widget.note.title);
    bodyController = TextEditingController(text: widget.note.body);
    _imagePaths = List<String>.from(widget.note.imagePaths);
    _isChecklistMode = widget.note.checklist.isNotEmpty;
    _colorValue = widget.note.colorValue;
    _isBold = widget.note.isBold;
    _isItalic = widget.note.isItalic;
    _isUnderlined = widget.note.isUnderlined;
    _textStyleType = widget.note.textStyleType;

    if (_isChecklistMode) {
      for (final item in widget.note.checklist) {
        _checklistEntries.add(
          _ChecklistEntry(text: item.text, isChecked: item.isChecked),
        );
      }
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    bodyController.dispose();
    for (final entry in _checklistEntries) {
      entry.dispose();
    }
    super.dispose();
  }

  void _save() {
    widget.note.title = titleController.text.trim();
    widget.note.imagePaths = List<String>.from(_imagePaths);
    widget.note.colorValue = _colorValue;
    widget.note.isBold = _isBold;
    widget.note.isItalic = _isItalic;
    widget.note.isUnderlined = _isUnderlined;
    widget.note.textStyleType = _textStyleType;

    if (_isChecklistMode) {
      widget.note.body = '';
      widget.note.checklist = _checklistEntries
          .where((e) => e.controller.text.trim().isNotEmpty)
          .map((e) => ChecklistItem(
                text: e.controller.text.trim(),
                isChecked: e.isChecked,
              ))
          .toList();
    } else {
      widget.note.body = bodyController.text.trim();
      widget.note.checklist = [];
    }

    // Don't save completely empty new notes
    if (widget.isNew &&
        widget.note.title.isEmpty &&
        widget.note.body.isEmpty &&
        widget.note.checklist.isEmpty &&
        widget.note.imagePaths.isEmpty) {
      Navigator.pop(context); // just go back
      return;
    }
    // Navigator.pop closes this screen and sends data back to HomePage
    Navigator.pop(context, widget.note);
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(source: source);
      if (picked != null && mounted) {
        setState(() {
          _imagePaths.add(picked.path);
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            source == ImageSource.camera
                ? 'Camera is not available on this device.'
                : 'Unable to pick image.',
          ),
        ),
      );
    }
  }

  void _toggleChecklistMode() {
    setState(() {
      if (_isChecklistMode) {
        final lines = _checklistEntries
            .map((e) => e.controller.text.trim())
            .where((t) => t.isNotEmpty)
            .toList();
        bodyController.text = lines.join('\n');
        for (final entry in _checklistEntries) {
          entry.dispose();
        }
        _checklistEntries.clear();
        _isChecklistMode = false;
      } else {
        final rawLines = bodyController.text
            .split('\n')
            .map((line) => line.trim())
            .where((line) => line.isNotEmpty)
            .toList();

        if (rawLines.isEmpty) {
          _checklistEntries.add(_ChecklistEntry());
        } else {
          for (final line in rawLines) {
            _checklistEntries.add(_ChecklistEntry(text: line));
          }
        }
        bodyController.clear();
        _isChecklistMode = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _checklistEntries.isNotEmpty) {
            _checklistEntries.last.focusNode.requestFocus();
          }
        });
      }
    });
  }

  void _addChecklistItem({int? afterIndex}) {
    final newEntry = _ChecklistEntry();
    setState(() {
      if (afterIndex != null && afterIndex + 1 < _checklistEntries.length) {
        _checklistEntries.insert(afterIndex + 1, newEntry);
      } else {
        _checklistEntries.add(newEntry);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        newEntry.focusNode.requestFocus();
      }
    });
  }

  void _removeChecklistItem(int index) {
    setState(() {
      final removed = _checklistEntries.removeAt(index);
      removed.dispose();
      if (_checklistEntries.isEmpty) {
        _isChecklistMode = false;
      }
    });
  }

  void _showAddOptionsSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: const Text('Take photo'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _pickImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.image_outlined),
                  title: const Text('Add image'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _pickImage(ImageSource.gallery);
                  },
                ),
                ListTile(
                  leading: Icon(
                    _isChecklistMode
                        ? Icons.notes_outlined
                        : Icons.check_box_outlined,
                  ),
                  title: Text(
                    _isChecklistMode ? 'Hide tick boxes' : 'Tick boxes',
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _toggleChecklistMode();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showColorPickerSheet() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = context.appColors;

    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Color',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _noteColors.map((colorVal) {
                          final isSelected = _colorValue == colorVal;
                          final swatchColor = colorVal != null
                              ? Color(colorVal)
                              : theme.scaffoldBackgroundColor;
                          return Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _colorValue = colorVal;
                                });
                                setSheetState(() {});
                              },
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: swatchColor,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSelected
                                        ? colorScheme.primary
                                        : appColors.cardBorder,
                                    width: isSelected ? 2.5 : 1,
                                  ),
                                ),
                                child: isSelected
                                    ? Icon(
                                        Icons.check,
                                        size: 20,
                                        color: colorScheme.primary,
                                      )
                                    : (colorVal == null
                                        ? Icon(
                                            Icons.format_color_reset_outlined,
                                            size: 20,
                                            color: appColors.mutedText,
                                          )
                                        : null),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  double _bodyFontSize() {
    switch (_textStyleType) {
      case 'h1':
        return 24;
      case 'h2':
        return 20;
      default:
        return 18;
    }
  }

  FontWeight _bodyFontWeight() {
    if (_isBold) return FontWeight.bold;
    if (_textStyleType == 'h1' || _textStyleType == 'h2') {
      return FontWeight.w600;
    }
    return FontWeight.normal;
  }

  TextStyle _formattedBodyTextStyle({bool isChecked = false}) {
    final hasCustomColor = _colorValue != null;
    final primaryText = hasCustomColor
        ? Colors.black87
        : Theme.of(context).colorScheme.onSurface;
    final mutedText = hasCustomColor
        ? Colors.black45
        : context.appColors.mutedText;
    final decorations = <TextDecoration>[];
    if (_isUnderlined) decorations.add(TextDecoration.underline);
    if (isChecked) decorations.add(TextDecoration.lineThrough);

    return TextStyle(
      fontSize: _bodyFontSize(),
      fontWeight: _bodyFontWeight(),
      fontStyle: _isItalic ? FontStyle.italic : FontStyle.normal,
      decoration: decorations.isEmpty
          ? TextDecoration.none
          : TextDecoration.combine(decorations),
      color: isChecked ? mutedText : primaryText,
    );
  }

  Widget _buildFormatChip({
    required Widget child,
    required bool selected,
    required VoidCallback onTap,
    required String tooltip,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasCustomColor = _colorValue != null;

    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? colorScheme.primaryContainer
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: IconTheme.merge(
            data: IconThemeData(
              color: selected
                  ? colorScheme.primary
                  : (hasCustomColor ? Colors.black87 : colorScheme.onSurface),
            ),
            child: DefaultTextStyle.merge(
              style: TextStyle(
                color: selected
                    ? colorScheme.primary
                    : (hasCustomColor ? Colors.black87 : colorScheme.onSurface),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormattingToolbar() {
    final borderColor = _colorValue != null
        ? Colors.black12
        : context.appColors.cardBorder;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: borderColor),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFormatChip(
                    tooltip: 'Heading 1',
                    selected: _textStyleType == 'h1',
                    onTap: () => setState(() {
                      _textStyleType = _textStyleType == 'h1' ? 'body' : 'h1';
                    }),
                    child: const Text(
                      'H1',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                  _buildFormatChip(
                    tooltip: 'Heading 2',
                    selected: _textStyleType == 'h2',
                    onTap: () => setState(() {
                      _textStyleType = _textStyleType == 'h2' ? 'body' : 'h2';
                    }),
                    child: const Text(
                      'H2',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                  _buildFormatChip(
                    tooltip: 'Normal text',
                    selected: _textStyleType == 'body',
                    onTap: () => setState(() {
                      _textStyleType = 'body';
                    }),
                    child: const Text(
                      'Aa',
                      style: TextStyle(fontSize: 15),
                    ),
                  ),
                  const SizedBox(width: 4),
                  _buildFormatChip(
                    tooltip: 'Bold',
                    selected: _isBold,
                    onTap: () => setState(() => _isBold = !_isBold),
                    child: const Icon(Icons.format_bold, size: 20),
                  ),
                  _buildFormatChip(
                    tooltip: 'Italic',
                    selected: _isItalic,
                    onTap: () => setState(() => _isItalic = !_isItalic),
                    child: const Icon(Icons.format_italic, size: 20),
                  ),
                  _buildFormatChip(
                    tooltip: 'Underline',
                    selected: _isUnderlined,
                    onTap: () =>
                        setState(() => _isUnderlined = !_isUnderlined),
                    child: const Icon(Icons.format_underlined, size: 20),
                  ),
                  _buildFormatChip(
                    tooltip: 'Clear formatting',
                    selected: false,
                    onTap: () => setState(() {
                      _isBold = false;
                      _isItalic = false;
                      _isUnderlined = false;
                      _textStyleType = 'body';
                    }),
                    child: const Icon(Icons.format_clear, size: 20),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 18),
            tooltip: 'Close formatting',
            onPressed: () => setState(() => _showFormattingBar = false),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePreview(String path, int index) {
    final imageWidget = kIsWeb
        ? Image.network(
            path,
            height: 180,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _brokenImagePlaceholder(),
          )
        : Image.file(
            File(path),
            height: 180,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _brokenImagePlaceholder(),
          );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: imageWidget,
          ),
          Positioned(
            top: 8,
            right: 8,
            child: Material(
              color: Colors.black54,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () {
                  setState(() {
                    _imagePaths.removeAt(index);
                  });
                },
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  child: Icon(Icons.close, size: 18, color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _brokenImagePlaceholder() {
    return Container(
      height: 140,
      width: double.infinity,
      color: context.appColors.searchBar,
      alignment: Alignment.center,
      child: Icon(
        Icons.broken_image_outlined,
        color: context.appColors.mutedText,
      ),
    );
  }

  Widget _buildChecklistBody() {
    final hasCustomColor = _colorValue != null;
    final mutedColor =
        hasCustomColor ? Colors.black45 : context.appColors.mutedText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < _checklistEntries.length; i++)
          Row(
            children: [
              Checkbox(
                value: _checklistEntries[i].isChecked,
                onChanged: (value) {
                  setState(() {
                    _checklistEntries[i].isChecked = value ?? false;
                  });
                },
              ),
              Expanded(
                child: TextField(
                  controller: _checklistEntries[i].controller,
                  focusNode: _checklistEntries[i].focusNode,
                  style: _formattedBodyTextStyle(
                    isChecked: _checklistEntries[i].isChecked,
                  ),
                  decoration: InputDecoration(
                    hintText: 'List item',
                    hintStyle: TextStyle(color: mutedColor),
                    border: InputBorder.none,
                  ),
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => _addChecklistItem(afterIndex: i),
                ),
              ),
              IconButton(
                icon: Icon(Icons.close, size: 18, color: mutedColor),
                tooltip: 'Remove item',
                onPressed: () => _removeChecklistItem(i),
              ),
            ],
          ),
        TextButton.icon(
          onPressed: () => _addChecklistItem(),
          icon: const Icon(Icons.add, size: 20),
          label: const Text('List item'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = context.appColors;
    final hasCustomColor = _colorValue != null;
    final bgColor =
        hasCustomColor ? Color(_colorValue!) : theme.scaffoldBackgroundColor;
    final fgColor = hasCustomColor ? Colors.black87 : colorScheme.onSurface;
    final hintColor = hasCustomColor ? Colors.black45 : appColors.mutedText;
    final borderColor = hasCustomColor ? Colors.black12 : appColors.cardBorder;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        foregroundColor: fgColor,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _save, // saving on back, just like Keep
        ),
        actions: [
          IconButton(icon: const Icon(Icons.check), onPressed: _save),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (int i = 0; i < _imagePaths.length; i++)
                      _buildImagePreview(_imagePaths[i], i),
                    TextField(
                      controller: titleController,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w500,
                        color: fgColor,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Title',
                        hintStyle: TextStyle(color: hintColor),
                        border: InputBorder.none,
                      ),
                    ),
                    if (_isChecklistMode)
                      _buildChecklistBody()
                    else
                      TextField(
                        controller: bodyController,
                        maxLines: null,
                        minLines: 12,
                        style: _formattedBodyTextStyle(),
                        decoration: InputDecoration(
                          hintText: 'Note',
                          hintStyle: TextStyle(color: hintColor),
                          border: InputBorder.none,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: bgColor,
          border: Border(
            top: BorderSide(color: borderColor),
          ),
        ),
        child: SafeArea(
          top: false,
          child: IconTheme(
            data: IconThemeData(color: fgColor),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_showFormattingBar) _buildFormattingToolbar(),
                SizedBox(
                  height: 52,
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.add_box_outlined),
                        tooltip: 'Add',
                        onPressed: _showAddOptionsSheet,
                      ),
                      IconButton(
                        icon: const Icon(Icons.palette_outlined),
                        tooltip: 'Background color',
                        onPressed: _showColorPickerSheet,
                      ),
                      IconButton(
                        icon: const Icon(Icons.text_format),
                        tooltip: 'Formatting',
                        onPressed: () {
                          setState(() {
                            _showFormattingBar = !_showFormattingBar;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
