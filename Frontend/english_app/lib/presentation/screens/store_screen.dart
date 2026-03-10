import 'package:english_app/core/utils/ad_helper.dart';
import 'package:english_app/data/datasources/points_remote_datasource.dart';
import 'package:flutter/material.dart';

class StoreScreen extends StatefulWidget {
  const StoreScreen({super.key});

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  final PointsRemoteDataSource _dataSource = PointsRemoteDataSource();
  final AdHelper _adHelper = AdHelper();
  bool _isAdLoaded = false;
  bool _isClaimingReward = false;
  int _balance = 0;

  @override
  void initState() {
    super.initState();
    _fetchBalance();
    _adHelper.initialize().then((_) {
      if (!mounted) return;
      _loadRewardedAd();
    });
  }

  void _loadRewardedAd() {
    _adHelper.createRewardedAd(() {
      if (!mounted) return;
      setState(() {
        _isAdLoaded = true;
      });
    });
  }

  Future<void> _fetchBalance() async {
    final balance = await _dataSource.getBalance();
    setState(() {
      _balance = balance;
    });
  }

  void _showAd() {
    if (_isClaimingReward) return;

    if (_isAdLoaded) {
      setState(() {
        _isClaimingReward = true;
      });

      _adHelper.showRewardedAd(
        onUserEarnedReward: () async {
          try {
            final points = await _dataSource.rewardAd();
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('You earned $points points!')),
              );
              await _fetchBalance();
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Error claiming reward: $e')),
              );
            }
          }
        },
        onAdDismissed: () {
          if (!mounted) return;
          setState(() {
            _isAdLoaded = false;
            _isClaimingReward = false;
          });
          _loadRewardedAd();
        },
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ad not ready yet. Please try again later.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Points Store')),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              color: Colors.deepPurple[100],
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Current Balance:',
                    style: TextStyle(fontSize: 18),
                  ),
                  Text(
                    '$_balance pts',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text(
                'Earn Points',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.movie, color: Colors.blue),
              title: const Text('Watch Video Ad'),
              subtitle: const Text(
                'Earn random points by watching rewarded ads',
              ),
              trailing: ElevatedButton(
                onPressed: (_isAdLoaded && !_isClaimingReward) ? _showAd : null,
                child: const Text('Watch'),
              ),
            ),
            const SizedBox(height: 16),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                'Points are now earned from rewarded ads only.',
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
