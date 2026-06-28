import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_drawing_board/flutter_drawing_board.dart';
import 'package:flutter_drawing_board/paint_contents.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:open_filex/open_filex.dart'; // yapilan pdf'i uygulamada direkt acacak ama simdi yapmadik
import 'package:share_plus/share_plus.dart'; // bir sonraki guncelelemde insallah jdnfijsdfnjndfj

class NoteDrawingScreen extends StatefulWidget {
  const NoteDrawingScreen({super.key});

  @override
  State<NoteDrawingScreen> createState() => _NoteDrawingScreenState();
}

enum SelectedTool { none, pen, highlighter, eraser }

class _NoteDrawingScreenState extends State<NoteDrawingScreen> {
  final List<DrawingController> _controllers = [DrawingController()];
  final PageController _pageController = PageController();

  int _currentIndex = 0;
  bool _showUI = true;
  SelectedTool _activeTool = SelectedTool.none;
  bool _isSettingsOpen = false;
  bool _isMoreMenuOpen = false;

  // Her araç için ayrı kalınlık cunku kalemin kalinligini dusurken silginin dusemesi sıkıntı jnfjıdnfıdj
  double _penStrokeWidth = 4.0;
  double _highlighterStrokeWidth = 15.0;
  double _eraserStrokeWidth = 20.0;

  Color _penColor = Colors.black;
  Color _highlighterColor = Colors.orange;

  DrawingController get _drawingController => _controllers[_currentIndex];

  Color get _currentActiveColor {
    if (_activeTool == SelectedTool.pen) return _penColor;
    if (_activeTool == SelectedTool.highlighter) return _highlighterColor;
    return Colors.black;
  }

  double get _currentStrokeWidth {
    switch (_activeTool) {
      case SelectedTool.pen:
        return _penStrokeWidth;
      case SelectedTool.highlighter:
        return _highlighterStrokeWidth;
      case SelectedTool.eraser:
        return _eraserStrokeWidth;
      default:
        return 4.0;
    }
  }

  @override
  void initState() {
    super.initState();
    // Uygulama açıldığında dikey moda zorla
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  @override
  void dispose() {
    //sadece dikey icin, yatay icin ugrastim olmadi reis sonra belki yatayda yapariz :(
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    for (var c in _controllers) c.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<File?> _generatePDF() async {
    try {
      final pdf = pw.Document();
      int addedPages = 0;

      for (int i = 0; i < _controllers.length; i++) {
        var controller = _controllers[i];
        var data = await controller.getImageData();
        if (data != null) {
          final imageData = data.buffer.asUint8List();
          final image = pw.MemoryImage(imageData);
          pdf.addPage(
            pw.Page(
              pageFormat: PdfPageFormat.a4,
              build: (pw.Context context) => pw.Center(child: pw.Image(image)),
            ),
          );
          addedPages++;
        }
      }
      if (addedPages == 0) return null;

      final output = await getApplicationDocumentsDirectory();
      final file = File(
        "${output.path}/Note_${DateTime.now().millisecondsSinceEpoch}.pdf",
      );
      await file.writeAsBytes(await pdf.save());
      return file;
    } catch (e) {
      return null;
    }
  }

  Future<void> _saveAndOpenPDF() async {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("PDF Hazırlanıyor...")));
    final file = await _generatePDF();
    if (file != null) {
      await OpenFilex.open(file.path);
      if (mounted) {
        setState(() => _isMoreMenuOpen = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("✅ Not Kaydedildi!"),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  Future<void> _sharePDF() async {
    final file = await _generatePDF();
    if (file != null) {
      await Share.shareXFiles([XFile(file.path)], text: 'Notlarım 📝');
      if (mounted) setState(() => _isMoreMenuOpen = false);
    }
  }

  void _addNewPage() {
    setState(() {
      _controllers.add(DrawingController());
      _isMoreMenuOpen = false;
    });
    Future.delayed(const Duration(milliseconds: 100), () {
      _pageController.jumpToPage(_controllers.length - 1);
    });
  }

  void _goToPreviousPage() {
    if (_currentIndex > 0) {
      _pageController.jumpToPage(_currentIndex - 1);
    }
  }

  void _goToNextPage() {
    if (_currentIndex < _controllers.length - 1) {
      _pageController.jumpToPage(_currentIndex + 1);
    }
  }

  void _updateSize(double val) {
    setState(() {
      switch (_activeTool) {
        case SelectedTool.pen:
          _penStrokeWidth = val;
          break;
        case SelectedTool.highlighter:
          _highlighterStrokeWidth = val;
          break;
        case SelectedTool.eraser:
          _eraserStrokeWidth = val;
          break;
        default:
          break;
      }
    });
    _applyStyle();
  }

  void _updateColor(Color color) {
    setState(() {
      if (_activeTool == SelectedTool.pen)
        _penColor = color;
      else if (_activeTool == SelectedTool.highlighter)
        _highlighterColor = color;
    });
    _applyStyle();
  }

  void _applyStyle() {
    if (_activeTool == SelectedTool.eraser) {
      _drawingController.setPaintContent(Eraser());
      _drawingController.setStyle(strokeWidth: _eraserStrokeWidth);
    } else if (_activeTool == SelectedTool.highlighter) {
      _drawingController.setPaintContent(SimpleLine());
      _drawingController.setStyle(
        strokeWidth: _highlighterStrokeWidth,
        color: _highlighterColor.withOpacity(0.4),
      );
    } else if (_activeTool == SelectedTool.pen) {
      _drawingController.setPaintContent(SimpleLine());
      _drawingController.setStyle(
        strokeWidth: _penStrokeWidth,
        color: _penColor,
      );
    }
  }

  void _handleToolTap(SelectedTool tool, VoidCallback onActivate) {
    setState(() {
      _isMoreMenuOpen = false;
      if (_activeTool == tool) {
        _isSettingsOpen = !_isSettingsOpen;
      } else {
        _activeTool = tool;
        _isSettingsOpen = false;
        onActivate();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade200,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.shade400,
                  blurRadius: 5,
                  offset: const Offset(2, 2),
                ),
              ],
            ),
            child: Stack(
              children: [
                // Çizim Sayfaları
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _controllers.length,
                    physics: const NeverScrollableScrollPhysics(),
                    onPageChanged: (index) {
                      setState(() => _currentIndex = index);
                      _applyStyle();
                    },
                    itemBuilder: (context, index) =>
                        DrawingPageWrapper(controller: _controllers[index]),
                  ),
                ),

                // Sol Toolbar
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: _buildMainToolbar(),
                ),

                // Ayarlar Paneli
                if (_showUI &&
                    _isSettingsOpen &&
                    _activeTool != SelectedTool.none)
                  Positioned(left: 80, top: 80, child: _buildSettingsPanel()),

                // More Menü
                if (_showUI && _isMoreMenuOpen)
                  Positioned(
                    left: 80,
                    bottom: 10, // Menü aşağı indirildi
                    child: _buildMoreOptionsPanel(),
                  ),

                // Kapat Butonu
                if (_showUI)
                  Positioned(
                    top: 15,
                    right: 15,
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.grey.shade300),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.shade200,
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.close,
                          color: Colors.red,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMainToolbar() {
    final isLastPage = _currentIndex >= _controllers.length - 1;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: 70,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: _showUI
            ? Colors.grey.shade50.withOpacity(0.95)
            : Colors.transparent,
        borderRadius: const BorderRadius.horizontal(left: Radius.circular(20)),
        border: _showUI
            ? Border(right: BorderSide(color: Colors.grey.shade300))
            : null,
      ),
      child: Column(
        children: [
          // Görünürlük
          _toolButton(
            _showUI ? Icons.visibility_off : Icons.visibility,
            Colors.purple,
            false,
                () {
              setState(() {
                _showUI = !_showUI;
                if (!_showUI) {
                  _activeTool = SelectedTool.none;
                  _isSettingsOpen = false;
                  _isMoreMenuOpen = false;
                }
              });
            },
          ),

          if (_showUI) ...[
            const Divider(),
            const SizedBox(height: 5),

            // Kalem
            _toolButton(
              Icons.edit,
              _penColor,
              _activeTool == SelectedTool.pen,
                  () => _handleToolTap(SelectedTool.pen, () => _applyStyle()),
            ),
            const SizedBox(height: 12),

            // Fosforlu
            _toolButton(
              Icons.brush,
              _highlighterColor,
              _activeTool == SelectedTool.highlighter,
                  () =>
                  _handleToolTap(SelectedTool.highlighter, () => _applyStyle()),
            ),
            const SizedBox(height: 12),

            // Silgi
            _toolButton(
              Icons.cleaning_services,
              Colors.grey,
              _activeTool == SelectedTool.eraser,
                  () => _handleToolTap(SelectedTool.eraser, () => _applyStyle()),
            ),

            const Spacer(),

            // Geri butonu
            _toolButton(
              Icons.arrow_back_ios_new,
              _currentIndex > 0 ? Colors.purple : Colors.grey.shade300,
              false,
              _currentIndex > 0 ? _goToPreviousPage : () {},
            ),

            // Sayfa göstergesi
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                "${_currentIndex + 1}/${_controllers.length}",
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            // İleri veya Yeni sayfa
            _toolButton(
              isLastPage ? Icons.add : Icons.arrow_forward_ios,
              isLastPage ? Colors.green : Colors.purple,
              false,
              isLastPage ? _addNewPage : _goToNextPage,
            ),


            const Divider(),
            const SizedBox(height: 5),
            // More menü
            _toolButton(
              Icons.more_horiz,
              Colors.purple.shade300,
              _isMoreMenuOpen,
                  () => setState(() {
                _isSettingsOpen = false;
                _isMoreMenuOpen = !_isMoreMenuOpen;
              }),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMoreOptionsPanel() {
    return Container(
      width: 200,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.purple.shade50,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: const Offset(2, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          _moreMenuItem(Icons.save, "Save to Files", _saveAndOpenPDF),
          const Divider(height: 1, color: Colors.white),
          _moreMenuItem(Icons.share, "Share PDF", _sharePDF),
        ],
      ),
    );
  }

  Widget _buildSettingsPanel() {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: const Offset(2, 4),
          ),
        ],
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _getToolName(),
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const Divider(),
          if (_activeTool != SelectedTool.eraser) ...[
            const Text(
              "Color",
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _colorCircle(Colors.black),
                _colorCircle(Colors.red),
                _colorCircle(Colors.blue),
                _colorCircle(Colors.green),
                _colorCircle(Colors.orange),
                _colorCircle(Colors.purple),
              ],
            ),
            const SizedBox(height: 15),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Size",
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              Text(
                "${_currentStrokeWidth.toInt()}",
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: _activeTool == SelectedTool.eraser
                  ? Colors.grey
                  : _currentActiveColor,
              thumbColor: _activeTool == SelectedTool.eraser
                  ? Colors.grey
                  : _currentActiveColor,
              trackHeight: 2,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            ),
            child: Slider(
              value: _currentStrokeWidth,
              min: 1,
              max: 50,
              onChanged: _updateSize,
            ),
          ),
          if (_activeTool == SelectedTool.eraser) ...[
            const SizedBox(height: 10),
            const Divider(),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: () {
                  _drawingController.clear();
                  setState(() {
                    _activeTool = SelectedTool.none;
                    _isSettingsOpen = false;
                  });
                },
                icon: const Icon(
                  Icons.delete_forever,
                  color: Colors.red,
                  size: 20,
                ),
                label: const Text(
                  "Clear Page",
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: TextButton.styleFrom(
                  backgroundColor: Colors.red.withOpacity(0.1),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _moreMenuItem(IconData icon, String text, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 20, color: Colors.purple.shade800),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: Colors.purple.shade900,
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _colorCircle(Color color) {
    bool isSelected = _currentActiveColor == color;
    return GestureDetector(
      onTap: () => _updateColor(color),
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: isSelected
              ? Border.all(color: Colors.grey.shade800, width: 2)
              : Border.all(color: Colors.grey.shade300),
        ),
      ),
    );
  }

  Widget _toolButton(
      IconData icon,
      Color color,
      bool isActive,
      VoidCallback onTap,
      ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isActive ? color.withOpacity(0.1) : Colors.white,
          shape: BoxShape.circle,
          border: isActive ? Border.all(color: color, width: 2.5) : null,
          boxShadow: [
            isActive
                ? BoxShadow(
              color: color.withOpacity(0.3),
              blurRadius: 8,
              spreadRadius: 1,
            )
                : BoxShadow(
              color: Colors.grey.shade300,
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, color: color, size: 22),
      ),
    );
  }

  String _getToolName() {
    switch (_activeTool) {
      case SelectedTool.pen:
        return "Pen Settings";
      case SelectedTool.highlighter:
        return "Highlighter";
      case SelectedTool.eraser:
        return "Eraser";
      default:
        return "";
    }
  }
}

class DrawingPageWrapper extends StatefulWidget {
  final DrawingController controller;
  const DrawingPageWrapper({super.key, required this.controller});
  @override
  State<DrawingPageWrapper> createState() => _DrawingPageWrapperState();
}

class _DrawingPageWrapperState extends State<DrawingPageWrapper>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        return DrawingBoard(
          controller: widget.controller,
          background: Container(
            width: constraints.maxWidth,
            height: constraints.maxHeight,
            color: Colors.white,
          ),
          showDefaultActions: false,
          showDefaultTools: false,
          boardPanEnabled: false,
          boardScaleEnabled: false,
        );
      },
    );
  }
}