import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../models/destination.dart';
import '../../models/destination_category.dart';
import '../../models/weather.dart';
import '../../routes/destination_route_args.dart';
import '../../services/destination_service.dart';
import '../../services/weather_service.dart';
import '../../widgets/destination_cards.dart';
import '../../widgets/destination_image.dart';

class TravelerDestinationDetailsScreen extends StatefulWidget {
  const TravelerDestinationDetailsScreen({super.key, required this.args});

  final DestinationRouteArgs args;

  @override
  State<TravelerDestinationDetailsScreen> createState() =>
      _TravelerDestinationDetailsScreenState();
}

class _TravelerDestinationDetailsScreenState
    extends State<TravelerDestinationDetailsScreen> {
  final _service = DestinationService();
  late final Stream<Destination?> _stream = _service.watchOne(widget.args.id);

  Widget _simple(Widget body) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: AppBar(),
    body: body,
  );

  @override
  Widget build(BuildContext context) {
    final preview = widget.args.destination;

    return StreamBuilder<Destination?>(
      stream: _stream,
      builder: (context, snap) {
        final waiting = snap.connectionState == ConnectionState.waiting;

        // While loading, show the card's data right away (Hero needs a target).
        if (waiting && preview == null && !snap.hasError) {
          return _simple(const Center(child: CircularProgressIndicator()));
        }

        // A permission error means the destination was hidden or suspended.
        final Destination? d =
        snap.hasError ? null : (waiting ? preview : snap.data);

        if (d == null || !d.isVisibleToTravelers) {
          return _simple(const _Unavailable());
        }
        return _buildPage(d);
      },
    );
  }

  Widget _buildPage(Destination d) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 300,
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                d.name,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: widget.args.heroTag,
                    child: DestinationImage(url: d.imageUrl, radius: 0),
                  ),
                  // Keeps the title and the back arrow readable
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x66000000), Colors.transparent, Color(0x99000000)],
                        stops: [0, 0.45, 1],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Country + rating
                  Row(
                    children: [
                      const Icon(Icons.location_on,
                          size: 18, color: AppColors.primary),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          d.country,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      RatingChip(destination: d),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Category + price
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          DestinationCategory.labelOf(d.category),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('from',
                              style: TextStyle(
                                  fontSize: 12, color: AppColors.textMuted)),
                          Text(
                            '${priceLabel(d)} / person',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppColors.accent,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // About
                  const _SectionTitle('About'),
                  const SizedBox(height: 8),
                  Text(
                    d.description,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.55,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Weather
                  const _SectionTitle('Weather'),
                  const SizedBox(height: 12),
                  _WeatherSection(
                    latitude: d.latitude,
                    longitude: d.longitude,
                  ),
                  const SizedBox(height: 28),

                  // Location
                  const _SectionTitle('Location'),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.explore_outlined,
                            color: AppColors.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SelectableText(
                            '${d.latitude}, ${d.longitude}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Activities (built in the next feature)
                  const _SectionTitle('Activities'),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Column(
                      children: [
                        Icon(Icons.hiking_rounded,
                            size: 36, color: AppColors.primary),
                        SizedBox(height: 8),
                        Text(
                          'Activities for this destination will appear here soon.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _Unavailable extends StatelessWidget {
  const _Unavailable();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.location_off_outlined,
                size: 64, color: AppColors.primary.withValues(alpha: 0.6)),
            const SizedBox(height: 16),
            const Text(
              'This destination is no longer available.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Go back'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w800,
      color: AppColors.textDark,
    ),
  );
}

// ---------------------------------------------------------------------------
// Weather

class _WeatherSection extends StatefulWidget {
  const _WeatherSection({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;

  @override
  State<_WeatherSection> createState() => _WeatherSectionState();
}

class _WeatherSectionState extends State<_WeatherSection> {
  final _service = WeatherService();
  late Future<WeatherReport> _future = _load();

  Future<WeatherReport> _load() => _service.fetch(
    latitude: widget.latitude,
    longitude: widget.longitude,
  );

  @override
  void didUpdateWidget(covariant _WeatherSection old) {
    super.didUpdateWidget(old);
    if (old.latitude != widget.latitude || old.longitude != widget.longitude) {
      _future = _load();
    }
  }

  void _retry() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FutureBuilder<WeatherReport>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const _WeatherLoading();
            }
            if (snap.hasError) {
              final error = snap.error;
              return _WeatherError(
                message: error is WeatherFailure
                    ? error.message
                    : 'Weather is not available right now.',
                onRetry: _retry,
              );
            }
            return _FadeIn(child: _WeatherContent(report: snap.data!));
          },
        ),
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Text(
            'Weather data by Open-Meteo.com',
            style: TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
        ),
      ],
    );
  }
}

/// Fades its child in (AnimatedOpacity) once it is first shown.
class _FadeIn extends StatefulWidget {
  const _FadeIn({required this.child});
  final Widget child;

  @override
  State<_FadeIn> createState() => _FadeInState();
}

class _FadeInState extends State<_FadeIn> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    opacity: _visible ? 1 : 0,
    duration: const Duration(milliseconds: 450),
    curve: Curves.easeOut,
    child: widget.child,
  );
}

class _WeatherLoading extends StatelessWidget {
  const _WeatherLoading();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 140,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 12),
          Text('Loading weather…',
              style: TextStyle(color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

class _WeatherError extends StatelessWidget {
  const _WeatherError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Icon(Icons.cloud_off_rounded,
              size: 40, color: AppColors.primary.withValues(alpha: 0.6)),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          const Text(
            'The weather is optional: you can still explore this destination.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class _WeatherContent extends StatelessWidget {
  const _WeatherContent({required this.report});

  final WeatherReport report;

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    final c = report.current;
    final condition = c.condition;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Current conditions
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.primary, AppColors.primaryDark],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(condition.icon, size: 56, color: Colors.white),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${c.temperature.round()}°C',
                          style: const TextStyle(
                            fontSize: 44,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          condition.label,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _Stat(Icons.thermostat_rounded, 'Feels like',
                      '${c.apparentTemperature.round()}°'),
                  _Stat(Icons.water_drop_outlined, 'Humidity', '${c.humidity}%'),
                  _Stat(Icons.air_rounded, 'Wind', '${c.windSpeed.round()} km/h'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Forecast
        if (report.daily.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Text(
              'No forecast available for the coming days.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted),
            ),
          )
        else
          SizedBox(
            height: 124,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: report.daily.length,
              itemBuilder: (_, i) {
                final day = report.daily[i];
                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: 10),
                  child: Container(
                    width: 82,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          i == 0 ? 'Today' : _weekdays[day.date.weekday - 1],
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        Icon(day.condition.icon,
                            size: 28, color: AppColors.primary),
                        Text(
                          '${day.max.round()}° / ${day.min.round()}°',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          (day.precipitationChance ?? 0) > 0
                              ? '${day.precipitationChance}% rain'
                              : ' ',
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 20, color: Colors.white70),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        Text(label,
            style: const TextStyle(fontSize: 12, color: Colors.white70)),
      ],
    );
  }
}