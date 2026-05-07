import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/quota.dart';
import '../services/api_service.dart';

class QuotaPanel extends StatefulWidget {
  final List<ProviderQuotas> quotas;
  final VoidCallback onRefresh;
  final bool isLoading;
  final String? configPath;
  final Future<void> Function(String providerName, DateTime date)?
      onSetPlanEndDate;
  final Future<void> Function(String providerName, String cookies)?
      onUpdateCookies;
  final Future<List<ModelInfo>> Function(
      String modelsUrl, Map<String, String> headers)? onFetchModels;
  final Map<String, Map<String, String>> providerHeaders;
  final Map<String, String> providerCookies;
  final Map<String, bool> cookieAuthProvider;

  const QuotaPanel({
    super.key,
    required this.quotas,
    required this.onRefresh,
    required this.isLoading,
    this.configPath,
    this.onSetPlanEndDate,
    this.onUpdateCookies,
    this.onFetchModels,
    this.providerHeaders = const {},
    this.providerCookies = const {},
    this.cookieAuthProvider = const {},
  });

  @override
  State<QuotaPanel> createState() => _QuotaPanelState();
}

class _QuotaPanelState extends State<QuotaPanel> {
  bool _showRemaining = true;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 320,
      constraints: const BoxConstraints(maxHeight: 400),
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(100),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          if (widget.isLoading)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (widget.quotas.isEmpty)
            _buildEmptyState()
          else
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                itemCount: widget.quotas.length,
                itemBuilder: (context, index) {
                  return _buildProviderCard(widget.quotas[index]);
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.grey.shade800,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Coding Plan Usage',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.configPath != null)
                _ClickableIcon(
                  icon: Icons.folder_open,
                  size: 14,
                  color: Colors.grey.shade400,
                  hoverColor: Colors.white,
                  tooltip: 'Copy config path',
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: widget.configPath!));
                  },
                ),
              const SizedBox(width: 6),
              _ClickableIcon(
                icon: _showRemaining
                    ? Icons.hourglass_bottom
                    : Icons.check_circle_outline,
                size: 14,
                color: Colors.grey.shade400,
                hoverColor: Colors.white,
                tooltip: _showRemaining
                    ? 'Showing remaining'
                    : 'Showing used',
                onTap: () =>
                    setState(() => _showRemaining = !_showRemaining),
              ),
              const SizedBox(width: 6),
              _ClickableIcon(
                icon: Icons.refresh,
                size: 16,
                color: Colors.white,
                hoverColor: Colors.blue.shade200,
                tooltip: 'Refresh',
                onTap: widget.isLoading ? null : widget.onRefresh,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'No providers configured.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 8),
            if (widget.configPath != null)
              SelectableText(
                widget.configPath!,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Colors.grey.shade600, fontSize: 10),
              ),
            const SizedBox(height: 8),
            const Text(
              'Add .json config files to the providers folder.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProviderCard(ProviderQuotas provider) {
    final hasCookieAuth = widget.cookieAuthProvider[provider.providerName] == true;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
      decoration: BoxDecoration(
        color: Colors.grey.shade800,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    provider.providerName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (provider.modelsUrl != null &&
                      widget.onFetchModels != null) ...[
                    const SizedBox(width: 4),
                    _ClickableIcon(
                      icon: Icons.smart_toy_outlined,
                      size: 12,
                      color: Colors.grey.shade500,
                      hoverColor: Colors.blue.shade300,
                      tooltip: 'View models',
                      onTap: () => _showModels(provider),
                    ),
                  ],
                  if (hasCookieAuth) ...[
                    const SizedBox(width: 4),
                    _ClickableIcon(
                      icon: Icons.cookie_outlined,
                      size: 12,
                      color: hasCookieAuth
                          ? Colors.orange.shade400
                          : Colors.grey.shade600,
                      hoverColor: Colors.orange.shade200,
                      tooltip: hasCookieAuth ? 'Edit cookies' : 'Set cookies',
                      onTap: () => _editCookies(provider),
                    ),
                  ],
                ],
              ),
              _buildEndDate(provider),
            ],
          ),
          const SizedBox(height: 6),
          if (provider.hasError)
            Text(
              'Error: ${provider.error}',
              style:
                  const TextStyle(color: Colors.redAccent, fontSize: 10),
            )
          else ...[
            if (provider.fiveHour != null)
              _buildBar('5H', provider.fiveHour!),
            if (provider.oneWeek != null && provider.oneMonth != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(child: _buildBar('1W', provider.oneWeek!)),
                  const SizedBox(width: 8),
                  Expanded(child: _buildBar('1M', provider.oneMonth!)),
                ],
              ),
            ] else ...[
              if (provider.oneWeek != null) ...[
                const SizedBox(height: 4),
                _buildBar('1W', provider.oneWeek!),
              ],
              if (provider.oneMonth != null) ...[
                const SizedBox(height: 4),
                _buildBar('1M', provider.oneMonth!),
              ],
            ],
          ],
          if (provider.checkedAt != null)
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                _formatCheckedAgo(provider.checkedAt!),
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 9,
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _formatCheckedAgo(DateTime checkedAt) {
    final diff = DateTime.now().difference(checkedAt);
    if (diff.inSeconds < 5) return 'just now';
    if (diff.inSeconds < 60) return '${diff.inSeconds}s ago';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    return '${diff.inHours}h ago';
  }

  Widget _buildEndDate(ProviderQuotas provider) {
    final date = provider.planEndDate;
    String dateStr;
    if (date != null) {
      final daysLeft = date.difference(DateTime.now()).inDays;
      final suffix =
          daysLeft > 0 ? '${daysLeft}d left' : 'Expired';
      dateStr =
          '${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')} $suffix';
    } else {
      dateStr = 'Set date';
    }

    final normalColor =
        date != null ? Colors.grey.shade500 : Colors.blue.shade300;

    return _ClickableText(
      text: dateStr,
      style: TextStyle(color: normalColor, fontSize: 10),
      hoverStyle: TextStyle(
        color: Colors.white,
        fontSize: 10,
        decoration: TextDecoration.underline,
        decorationColor: Colors.white54,
      ),
      onTap: () => _pickDate(provider),
    );
  }

  Future<void> _showModels(ProviderQuotas provider) async {
    if (provider.modelsUrl == null || widget.onFetchModels == null) return;
    final headers =
        widget.providerHeaders[provider.providerName] ?? <String, String>{};
    showDialog(
      context: context,
      builder: (ctx) => _ModelsDialog(
        providerName: provider.providerName,
        onFetch: () =>
            widget.onFetchModels!(provider.modelsUrl!, headers),
      ),
    );
  }

  Future<void> _editCookies(ProviderQuotas provider) async {
    if (widget.onUpdateCookies == null) return;
    final currentCookies =
        widget.providerCookies[provider.providerName] ?? '';
    final controller = TextEditingController(text: currentCookies);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => _CookieEditDialog(
        providerName: provider.providerName,
        initialCookies: currentCookies,
        controller: controller,
      ),
    );
    if (result != null) {
      await widget.onUpdateCookies!(provider.providerName, result);
    }
  }

  Future<void> _pickDate(ProviderQuotas provider) async {
    final initial = provider.planEndDate ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Colors.blue,
              surface: Colors.grey,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && widget.onSetPlanEndDate != null) {
      await widget.onSetPlanEndDate!(provider.providerName, picked);
    }
  }

  Widget _buildBar(String label, QuotaPeriod quota) {
    final usedPercent = quota.quota > 0 ? quota.used / quota.quota : 0.0;
    final remainPercent = quota.quota > 0 ? quota.remain / quota.quota : 0.0;
    final displayPercent = _showRemaining ? remainPercent : usedPercent;
    final barLabel = quota.isPercent
        ? quota.displayValue
        : '${_showRemaining ? quota.remain : quota.used}/${quota.quota}';

    Color barColor;
    if (usedPercent < 0.5) {
      barColor = Colors.green;
    } else if (usedPercent < 0.8) {
      barColor = Colors.orange;
    } else {
      barColor = Colors.redAccent;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style:
                    TextStyle(color: Colors.grey.shade400, fontSize: 10)),
            Text(barLabel,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w500)),
          ],
        ),
        const SizedBox(height: 2),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: displayPercent,
            backgroundColor: Colors.grey.shade700,
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
            minHeight: 4,
          ),
        ),
      ],
    );
  }
}

class _ClickableIcon extends StatefulWidget {
  final IconData icon;
  final double size;
  final Color color;
  final Color hoverColor;
  final String? tooltip;
  final VoidCallback? onTap;

  const _ClickableIcon({
    required this.icon,
    required this.size,
    required this.color,
    required this.hoverColor,
    this.tooltip,
    this.onTap,
  });

  @override
  State<_ClickableIcon> createState() => _ClickableIconState();
}

class _ClickableIconState extends State<_ClickableIcon> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Tooltip(
          message: widget.tooltip ?? '',
          preferBelow: false,
          child: Icon(
            widget.icon,
            color: _hovering ? widget.hoverColor : widget.color,
            size: widget.size,
          ),
        ),
      ),
    );
  }
}

class _ClickableText extends StatefulWidget {
  final String text;
  final TextStyle style;
  final TextStyle hoverStyle;
  final VoidCallback? onTap;

  const _ClickableText({
    required this.text,
    required this.style,
    required this.hoverStyle,
    this.onTap,
  });

  @override
  State<_ClickableText> createState() => _ClickableTextState();
}

class _ClickableTextState extends State<_ClickableText> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Text(
          widget.text,
          style: _hovering ? widget.hoverStyle : widget.style,
        ),
      ),
    );
  }
}

class _CookieEditDialog extends StatelessWidget {
  final String providerName;
  final String initialCookies;
  final TextEditingController controller;

  const _CookieEditDialog({
    required this.providerName,
    required this.initialCookies,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.grey.shade900,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Container(
        width: 400,
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '$providerName Cookies',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                _ClickableIcon(
                  icon: Icons.close,
                  size: 16,
                  color: Colors.grey.shade400,
                  hoverColor: Colors.white,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Paste cookies from your browser (key1=value1; key2=value2)',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 10),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: controller,
              maxLines: 5,
              style: const TextStyle(color: Colors.white, fontSize: 11),
              decoration: InputDecoration(
                hintText: 'Cookie: key1=value1; key2=value2',
                hintStyle: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                filled: true,
                fillColor: Colors.grey.shade800,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 8),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text('Cancel',
                      style: TextStyle(color: Colors.grey.shade400)),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () =>
                      Navigator.of(context).pop(controller.text),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade700,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Save', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ModelsDialog extends StatefulWidget {
  final String providerName;
  final Future<List<ModelInfo>> Function() onFetch;

  const _ModelsDialog({
    required this.providerName,
    required this.onFetch,
  });

  @override
  State<_ModelsDialog> createState() => _ModelsDialogState();
}

class _ModelsDialogState extends State<_ModelsDialog> {
  List<ModelInfo>? _models;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final models = await widget.onFetch();
      if (mounted) {
        setState(() {
          _models = models;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.grey.shade900,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Container(
        width: 360,
        constraints: const BoxConstraints(maxHeight: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey.shade800,
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(10)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${widget.providerName} Models',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  _ClickableIcon(
                    icon: Icons.close,
                    size: 16,
                    color: Colors.grey.shade400,
                    hoverColor: Colors.white,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  _error!,
                  style: const TextStyle(
                      color: Colors.redAccent, fontSize: 12),
                ),
              )
            else if (_models == null || _models!.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'No models found.',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(8),
                  itemCount: _models!.length,
                  itemBuilder: (context, index) {
                    final m = _models![index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 4),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade800,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.memory,
                              size: 12, color: Colors.grey.shade500),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  m.name.isNotEmpty ? m.name : m.id,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                if (m.ownedBy.isNotEmpty)
                                  Text(
                                    m.ownedBy,
                                    style: TextStyle(
                                      color: Colors.grey.shade500,
                                      fontSize: 9,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
