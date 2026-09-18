import 'package:flutter/material.dart';
import 'package:report_tares/services/master_data_service.dart';
import 'package:report_tares/services/master_data_cache_service.dart';
import 'package:report_tares/services/supabase_service.dart';

class MasterDataDebugWidget extends StatefulWidget {
  const MasterDataDebugWidget({super.key});

  @override
  State<MasterDataDebugWidget> createState() => _MasterDataDebugWidgetState();
}

class _MasterDataDebugWidgetState extends State<MasterDataDebugWidget> {
  Map<String, dynamic> _cacheStats = {};
  Map<String, dynamic> _serviceStats = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() => _isLoading = true);
    
    final cacheStats = await MasterDataCacheService.getCacheStats();
    final serviceStats = MasterDataService.getCacheStats();
    
    setState(() {
      _cacheStats = cacheStats;
      _serviceStats = serviceStats;
      _isLoading = false;
    });
  }

  Future<void> _refreshData() async {
    await MasterDataService.clearCache();
    await MasterDataService.fetchMasterItems();
    await _loadStats();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Master Data Debug',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Row(
                children: [
                  if (_isLoading)
                    const Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  ElevatedButton.icon(
                    onPressed: _isLoading ? null : _refreshData,
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Refresh'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          // Supabase Status
          _buildStatusCard(
            'Supabase Connection',
            [
              _buildStatusItem('Initialized', SupabaseService.isInitialized),
              _buildStatusItem('Configured', SupabaseService.isConfigured),
            ],
            theme,
          ),
          const SizedBox(height: 12),
          
          // Cache Status
          _buildStatusCard(
            'Cache Status',
            [
              _buildStatusItem('Item Count', _cacheStats['itemCount']?.toString() ?? '0'),
              _buildStatusItem('Valid', _cacheStats['isValid'] ?? false),
              _buildStatusItem('Cache Age', '${_cacheStats['cacheAgeMinutes'] ?? 'N/A'} min'),
              _buildStatusItem('Memory Cache', _serviceStats['itemCount']?.toString() ?? '0'),
              _buildStatusItem('Memory Valid', _serviceStats['isCacheValid'] ?? false),
            ],
            theme,
          ),
          const SizedBox(height: 12),
          
          // Actions
          _buildStatusCard(
            'Actions',
            [
              _buildActionButton(
                'Clear Cache',
                () async {
                  await MasterDataService.clearCache();
                  await _loadStats();
                },
                Colors.red,
              ),
              _buildActionButton(
                'Force Fetch from Supabase',
                () async {
                  await MasterDataService.fetchMasterItems();
                  await _loadStats();
                },
                Colors.blue,
              ),
            ],
            theme,
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard(String title, List<Widget> children, ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildStatusItem(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value.toString(),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: value is bool 
                  ? (value ? Colors.green : Colors.orange)
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(String label, VoidCallback onPressed, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
        ),
        child: Text(label),
      ),
    );
  }
}
