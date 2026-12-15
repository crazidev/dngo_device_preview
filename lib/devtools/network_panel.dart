import 'package:dartnative/dartnative.dart';

import '../device_preview/device_preview_state.dart';
import 'network_format.dart';
import 'studio_theme.dart';

enum _DetailTab { headers, payload, response, timing }

/// Chrome-style Network panel: status and method on each row, and a detail
/// view for headers, query, request body, and a colored JSON response.
class NetworkPanel extends StatefulWidget {
  const NetworkPanel({
    super.key,
    required this.controller,
    required this.palette,
  });

  final DevicePreviewController controller;
  final StudioPalette palette;

  @override
  State<NetworkPanel> createState() => _NetworkPanelState();
}

class _NetworkPanelState extends State<NetworkPanel> {
  final TextEditingController _filter = TextEditingController();
  NetworkKind? _kind;
  String? _selectedId;
  _DetailTab _tab = _DetailTab.headers;
  bool _pretty = true;
  String _query = '';

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final logs = widget.controller.networkLogs.watch(context);
    final recording = widget.controller.networkRecording.watch(context);
    final preserve = widget.controller.networkPreserveLog.watch(context);
    if (_selectedId != null && !logs.any((entry) => entry.id == _selectedId)) {
      _selectedId = null;
    }
    NetworkLogEntry? selected;
    if (_selectedId != null) {
      for (final entry in logs) {
        if (entry.id == _selectedId) {
          selected = entry;
          break;
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (selected == null)
          _toolbar(palette, logs, recording, preserve)
        else
          _detailHeader(palette, selected),
        Expanded(
          child: selected == null
              ? _logList(palette, logs)
              : _detailBody(palette, selected),
        ),
      ],
    );
  }

  Widget _toolbar(
    StudioPalette palette,
    List<NetworkLogEntry> logs,
    bool recording,
    bool preserve,
  ) {
    final shown = _visible(logs).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _filter,
                  onChanged: (value) => setState(() => _query = value),
                  style: TextStyle(color: palette.textPrimary, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Filter by name, status, method',
                    filled: true,
                    fillColor: palette.cardBg,
                    prefixIcon: Icon(
                      CupertinoIcons.search,
                      size: 15,
                      color: palette.textTertiary,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(9),
                      borderSide:
                          BorderSide(color: palette.hairline, width: 0.8),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(9),
                      borderSide:
                          BorderSide(color: palette.hairline, width: 0.8),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(9),
                      borderSide: BorderSide(color: palette.accent, width: 1.3),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _IconTap(
                palette: palette,
                tooltipActive: recording,
                icon: CupertinoIcons.circle_fill,
                iconColor: recording ? palette.danger : palette.textTertiary,
                onTap: () =>
                    widget.controller.networkRecording.value = !recording,
              ),
              const SizedBox(width: 6),
              _IconTap(
                palette: palette,
                tooltipActive: false,
                icon: CupertinoIcons.trash,
                iconColor: palette.textSecondary,
                onTap: widget.controller.clearNetworkLogs,
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChip(
                  label: 'All',
                  selected: _kind == null,
                  palette: palette,
                  onTap: () => setState(() => _kind = null),
                ),
                for (final kind in NetworkKind.values) ...[
                  const SizedBox(width: 6),
                  _FilterChip(
                    label: _kindName(kind),
                    selected: _kind == kind,
                    palette: palette,
                    onTap: () => setState(() => _kind = kind),
                  ),
                ],
                const SizedBox(width: 6),
                _FilterChip(
                  label: 'Preserve',
                  selected: preserve,
                  palette: palette,
                  onTap: () =>
                      widget.controller.networkPreserveLog.value = !preserve,
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            shown == logs.length
                ? '${logs.length} requests${recording ? '' : ' · paused'}'
                : '$shown / ${logs.length} requests',
            style: TextStyle(
              color: palette.textTertiary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _logList(StudioPalette palette, List<NetworkLogEntry> logs) {
    final visible = _visible(logs);
    if (logs.isEmpty) {
      return _empty(
        palette,
        'No network requests yet',
        'Browse a page. Each navigation is logged with status, method, headers, query, and body.',
      );
    }
    if (visible.isEmpty) {
      return _empty(palette, 'No matching requests', 'Try another filter.');
    }
    var maxMs = 1;
    for (final entry in visible) {
      final ms = entry.durationMs ?? 0;
      if (ms > maxMs) maxMs = ms;
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
      itemCount: visible.length,
      itemBuilder: (context, index) {
        final entry = visible[index];
        return _LogRow(
          entry: entry,
          palette: palette,
          maxMs: maxMs,
          onTap: () => setState(() {
            _selectedId = entry.id;
            _tab = _DetailTab.headers;
            _pretty = true;
          }),
        );
      },
    );
  }

  List<NetworkLogEntry> _visible(List<NetworkLogEntry> logs) {
    final query = _query.trim().toLowerCase();
    return [
      for (final entry in logs)
        if (_kind == null || entry.kind == _kind)
          if (query.isEmpty ||
              entry.url.toLowerCase().contains(query) ||
              entry.name.toLowerCase().contains(query) ||
              entry.method.toLowerCase().contains(query) ||
              entry.kindLabel.toLowerCase().contains(query) ||
              (entry.statusCode?.toString().contains(query) ?? false))
            entry,
    ];
  }

  Widget _detailHeader(StudioPalette palette, NetworkLogEntry entry) {
    final statusColor = networkStatusColor(entry, palette);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => setState(() => _selectedId = null),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(
                    CupertinoIcons.chevron_left,
                    size: 18,
                    color: palette.accent,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _detailSummary(entry),
                      maxLines: 2,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final item in _DetailTab.values) ...[
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _tab = item),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color:
                            _tab == item ? palette.accent : palette.controlBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          _tabName(item),
                          style: TextStyle(
                            color: _tab == item
                                ? const Color(0xFFFFFFFF)
                                : palette.textPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _detailBody(StudioPalette palette, NetworkLogEntry entry) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 28),
      children: [
        switch (_tab) {
          _DetailTab.headers => _headers(palette, entry),
          _DetailTab.payload => _payload(palette, entry),
          _DetailTab.response => _response(palette, entry),
          _DetailTab.timing => _timing(palette, entry),
        },
      ],
    );
  }

  Widget _headers(StudioPalette palette, NetworkLogEntry entry) {
    final responseHeaders = _sorted(entry.responseHeaders);
    final requestHeaders = _sorted(entry.requestHeaders);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (entry.phase == NetworkPhase.failed && entry.error != null) ...[
          Text(
            entry.error!,
            style: TextStyle(
              color: palette.danger,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
        ],
        _section('GENERAL', palette),
        const SizedBox(height: 6),
        _block(
          palette,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Request URL',
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                entry.url,
                selectable: true,
                style: TextStyle(color: palette.textPrimary, fontSize: 12.5),
              ),
              const SizedBox(height: 8),
              _kv('Request Method', entry.method, palette),
              _kv(
                'Status Code',
                entry.statusCode == null
                    ? (entry.phase == NetworkPhase.pending
                        ? 'Pending'
                        : 'Failed')
                    : '${entry.statusCode} ${entry.statusText ?? ''}'.trim(),
                palette,
                valueColor: networkStatusColor(entry, palette),
              ),
              _kv('Type', entry.kindLabel, palette),
              _kv('Initiator', entry.initiator, palette),
              if (entry.mimeType != null)
                _kv('MIME Type', entry.mimeType!, palette),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _section('RESPONSE HEADERS', palette),
        const SizedBox(height: 6),
        _headerBlock(
            palette, responseHeaders, entry.phase == NetworkPhase.pending),
        const SizedBox(height: 12),
        _section('REQUEST HEADERS', palette),
        const SizedBox(height: 6),
        _headerBlock(palette, requestHeaders, false),
      ],
    );
  }

  Widget _payload(StudioPalette palette, NetworkLogEntry entry) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _section('QUERY STRING PARAMETERS', palette),
        const SizedBox(height: 6),
        if (entry.query.isEmpty)
          _muted(palette, 'No query string')
        else
          _block(
            palette,
            child: Column(
              children: [
                for (final key in entry.query.keys)
                  _kv(key, entry.query[key]!, palette),
              ],
            ),
          ),
        const SizedBox(height: 12),
        _section('REQUEST BODY', palette),
        const SizedBox(height: 6),
        if (entry.requestBody == null || entry.requestBody!.trim().isEmpty)
          _muted(palette, 'No request body')
        else if (entry.isJsonRequest)
          _JsonBody(
            text: entry.requestBody!,
            mime: 'application/json',
            pretty: true,
            truncated: false,
            palette: palette,
          )
        else
          _plainBody(palette, entry.requestBody!),
      ],
    );
  }

  Widget _response(StudioPalette palette, NetworkLogEntry entry) {
    if (entry.phase == NetworkPhase.pending) {
      return _muted(palette, 'Waiting for response…');
    }
    if (entry.bodyOmitted) {
      return _muted(
        palette,
        'Binary response omitted (${formatBytes(entry.sizeBytes)}). Headers and status are above.',
      );
    }
    final body = entry.responseBody;
    if (body == null || body.isEmpty) {
      return _muted(palette, entry.error ?? 'Empty response body');
    }
    final json = looksLikeJson(body, entry.mimeType);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
                child:
                    _section(json ? 'RESPONSE · JSON' : 'RESPONSE', palette)),
            if (json)
              GestureDetector(
                onTap: () => setState(() => _pretty = !_pretty),
                child: Text(
                  _pretty ? 'Raw' : 'Pretty',
                  style: TextStyle(
                    color: palette.accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        if (json && _pretty)
          _JsonBody(
            text: body,
            mime: entry.mimeType,
            pretty: true,
            truncated: entry.bodyTruncated,
            palette: palette,
          )
        else
          _plainBody(palette, body, truncated: entry.bodyTruncated),
      ],
    );
  }

  Widget _timing(StudioPalette palette, NetworkLogEntry entry) {
    return _block(
      palette,
      child: Column(
        children: [
          _kv('Started', _clock(entry.startedAt), palette),
          _kv(
            'Waiting',
            entry.durationMs == null
                ? 'Pending'
                : formatDuration(entry.durationMs),
            palette,
          ),
          if (entry.pageLoadMs != null)
            _kv('Page load', formatDuration(entry.pageLoadMs), palette),
          _kv('Size', formatBytes(entry.sizeBytes), palette),
          _kv('Initiator', entry.initiator, palette),
          if (entry.mimeType != null)
            _kv('MIME Type', entry.mimeType!, palette),
        ],
      ),
    );
  }

  Widget _headerBlock(
    StudioPalette palette,
    Map<String, String> headers,
    bool pending,
  ) {
    if (headers.isEmpty) {
      return _muted(palette, pending ? 'Waiting for response…' : 'No headers');
    }
    return _block(
      palette,
      child: Column(
        children: [
          for (final key in headers.keys) _kv(key, headers[key]!, palette),
        ],
      ),
    );
  }

  Widget _empty(StudioPalette palette, String title, String subtitle) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              CupertinoIcons.arrow_right_arrow_left,
              size: 28,
              color: palette.textTertiary,
            ),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(color: palette.textSecondary, fontSize: 12.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogRow extends StatelessWidget {
  const _LogRow({
    required this.entry,
    required this.palette,
    required this.maxMs,
    required this.onTap,
  });

  final NetworkLogEntry entry;
  final StudioPalette palette;
  final int maxMs;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = networkStatusColor(entry, palette);
    final fraction = entry.durationMs == null
        ? 0.0
        : (entry.durationMs! / maxMs).clamp(0.05, 1.0).toDouble();
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        decoration: BoxDecoration(
          color: palette.cardBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: palette.hairline, width: 0.7),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 3, color: statusColor),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 7, 10, 7),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              SizedBox(
                                width: 34,
                                child: Text(
                                  statusLabel(entry),
                                  style: TextStyle(
                                    color: statusColor,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  entry.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: palette.textPrimary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                entry.durationMs == null
                                    ? ''
                                    : formatDuration(entry.durationMs),
                                style: TextStyle(
                                  color: palette.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Text(
                                entry.method,
                                style: TextStyle(
                                  color: _methodColor(entry.method, palette),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  '  ·  ${entry.host}  ·  ${entry.kindLabel}  ·  ${formatBytes(entry.sizeBytes)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: palette.textSecondary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (entry.durationMs != null)
              SizedBox(
                height: 3,
                child: Stack(
                  children: [
                    Container(color: palette.controlBg),
                    FractionallySizedBox(
                      widthFactor: fraction,
                      alignment: Alignment.centerLeft,
                      child:
                          Container(color: statusColor.withValues(alpha: 0.85)),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _JsonBody extends StatelessWidget {
  const _JsonBody({
    required this.text,
    required this.mime,
    required this.pretty,
    required this.truncated,
    required this.palette,
  });

  final String text;
  final String? mime;
  final bool pretty;
  final bool truncated;
  final StudioPalette palette;

  @override
  Widget build(BuildContext context) {
    final formatted = pretty ? formatBody(text, mime: mime) : text;
    final clipped = formatted.length > kMaxColoredBodyChars;
    final shown =
        clipped ? formatted.substring(0, kMaxColoredBodyChars) : formatted;
    final tokens = pretty && looksLikeJson(shown, mime)
        ? colorizeJson(shown)
        : [JsonToken(shown, JsonTone.plain)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _codeBlock(
          palette,
          Text.rich(
            TextSpan(
              style: _codeStyle(palette),
              children: [
                for (final token in tokens)
                  TextSpan(
                    text: token.text,
                    style: TextStyle(color: jsonToneColor(token.tone, palette)),
                  ),
              ],
            ),
          ),
        ),
        if (clipped || truncated) ...[
          const SizedBox(height: 6),
          Text(
            'Truncated for preview',
            style: TextStyle(
              color: palette.textTertiary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}

class _IconTap extends StatelessWidget {
  const _IconTap({
    required this.palette,
    required this.icon,
    required this.iconColor,
    required this.onTap,
    required this.tooltipActive,
  });

  final StudioPalette palette;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;
  final bool tooltipActive;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: tooltipActive
              ? palette.danger.withValues(alpha: 0.12)
              : palette.cardBg,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: palette.hairline, width: 0.7),
        ),
        child: Center(child: Icon(icon, size: 14, color: iconColor)),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final StudioPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? palette.accent : palette.cardBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? palette.accent : palette.hairline,
            width: 0.7,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? const Color(0xFFFFFFFF) : palette.textPrimary,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

Widget _section(String text, StudioPalette palette) {
  return Text(
    text,
    style: TextStyle(
      color: palette.textTertiary,
      fontSize: 10.5,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.7,
    ),
  );
}

Widget _block(StudioPalette palette, {required Widget child}) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: palette.cardBg,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: palette.hairline, width: 0.7),
    ),
    child: child,
  );
}

Widget _kv(
  String name,
  String value,
  StudioPalette palette, {
  Color? valueColor,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 116,
          child: Text(
            name,
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            selectable: true,
            style: TextStyle(
              color: valueColor ?? palette.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _muted(StudioPalette palette, String text) {
  return Text(
    text,
    style: TextStyle(color: palette.textSecondary, fontSize: 12.5),
  );
}

Widget _plainBody(StudioPalette palette, String text,
    {bool truncated = false}) {
  final clipped = text.length > kMaxColoredBodyChars;
  final shown = clipped ? text.substring(0, kMaxColoredBodyChars) : text;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _codeBlock(
        palette,
        Text(shown, selectable: true, style: _codeStyle(palette)),
      ),
      if (clipped || truncated) ...[
        const SizedBox(height: 6),
        Text(
          'Truncated for preview',
          style: TextStyle(
            color: palette.textTertiary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ],
  );
}

Widget _codeBlock(StudioPalette palette, Widget child) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: palette.isDark ? const Color(0xFF1E1E1E) : const Color(0xFFF4F6F8),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: palette.hairline, width: 0.7),
    ),
    child: child,
  );
}

TextStyle _codeStyle(StudioPalette palette) {
  return TextStyle(
    fontFamily: 'Menlo',
    fontSize: 11.5,
    height: 1.45,
    color: palette.textPrimary,
  );
}

Map<String, String> _sorted(Map<String, String> headers) {
  final keys = headers.keys.toList()..sort();
  return {for (final key in keys) key: headers[key]!};
}

String _kindName(NetworkKind kind) => switch (kind) {
      NetworkKind.doc => 'Doc',
      NetworkKind.fetch => 'Fetch',
      NetworkKind.js => 'JS',
      NetworkKind.css => 'CSS',
      NetworkKind.img => 'Img',
      NetworkKind.font => 'Font',
      NetworkKind.media => 'Media',
      NetworkKind.other => 'Other',
    };

String _tabName(_DetailTab tab) => switch (tab) {
      _DetailTab.headers => 'Headers',
      _DetailTab.payload => 'Payload',
      _DetailTab.response => 'Response',
      _DetailTab.timing => 'Timing',
    };

String _detailSummary(NetworkLogEntry entry) {
  final status = '${statusLabel(entry)} ${entry.statusText ?? ''}'.trim();
  final timing =
      entry.durationMs == null ? 'Pending' : formatDuration(entry.durationMs);
  return '$status  ·  ${entry.method}  ·  ${entry.kindLabel}'
      '  ·  ${formatBytes(entry.sizeBytes)}  ·  $timing';
}

String _clock(DateTime time) {
  final local = time.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  String three(int n) => n.toString().padLeft(3, '0');
  return '${two(local.hour)}:${two(local.minute)}:${two(local.second)}.${three(local.millisecond)}';
}

Color networkStatusColor(NetworkLogEntry entry, StudioPalette palette) {
  final code = entry.statusCode;
  if (entry.phase == NetworkPhase.pending || code == null) {
    return entry.phase == NetworkPhase.failed
        ? palette.danger
        : palette.textTertiary;
  }
  if (code >= 500) return palette.danger;
  if (code >= 400) return palette.warning;
  if (code >= 300) return palette.accent;
  if (code >= 200) return palette.success;
  return palette.textSecondary;
}

Color jsonToneColor(JsonTone tone, StudioPalette palette) {
  final dark = palette.isDark;
  return switch (tone) {
    JsonTone.key => dark ? const Color(0xFFC586C0) : const Color(0xFF881391),
    JsonTone.string => dark ? const Color(0xFFCE9178) : const Color(0xFFC41A16),
    JsonTone.number => dark ? const Color(0xFFB5CEA8) : const Color(0xFF1C00CF),
    JsonTone.keyword =>
      dark ? const Color(0xFF569CD6) : const Color(0xFF1C00CF),
    JsonTone.plain => dark ? const Color(0xFFD4D4D4) : const Color(0xFF24292F),
  };
}

Color _methodColor(String method, StudioPalette palette) {
  return switch (method.toUpperCase()) {
    'POST' => palette.success,
    'PUT' || 'PATCH' => palette.warning,
    'DELETE' => palette.danger,
    'HEAD' => palette.accent,
    _ => palette.textSecondary,
  };
}
