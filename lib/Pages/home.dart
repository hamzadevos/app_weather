import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:weather/weather.dart';
import 'package:app_weather/consts.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final WeatherFactory _wf = WeatherFactory(OPENWEATHER_API_KEY);
  Weather? _weather;
  String? _cityName;
  String _locationMessage = "";
  bool _isLoading = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();

    _fetchWeather();
  }

  Future<void> _fetchWeather({String? cityName}) async {
    setState(() => _isLoading = true);
    try {
      Weather weather;
      String? targetCity = cityName ?? _cityName;

      if (targetCity != null && targetCity.isNotEmpty) {
        weather = await _wf.currentWeatherByCityName(targetCity);
      } else {
        Position? position = await _getCurrentPosition();
        if (position == null) return;

        List<Placemark> placemarks =
        await placemarkFromCoordinates(position.latitude, position.longitude);
        String? city = placemarks.isNotEmpty ? placemarks[0].locality : null;

        if (city == null) {
          setState(() {
            _locationMessage = "Unable to determine city.";
            _weather = null;
            _isLoading = false;
          });
          return;
        }
        weather = await _wf.currentWeatherByCityName(city);
        targetCity = city;
      }

      setState(() {
        _weather = weather;
        _cityName = targetCity;
        _locationMessage = "Current location: $targetCity";
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _locationMessage = "Error: ${e.toString().split(':').last.trim()}";
        _weather = null;
        _isLoading = false;
      });
    }
  }

  Future<Position?> _getCurrentPosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() {
        _locationMessage = "Location services are disabled.";
        _isLoading = false;
      });
      return null;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() {
          _locationMessage = "Location permissions denied.";
          _isLoading = false;
        });
        return null;
      }
    }

    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.center,
            end: Alignment.topCenter,
            colors: [Color(0xFFE6A519), Color(0xFFE05B19)],
          ),
        ),
        child: _buildUI(),
      ),
    );
  }

  Widget _buildUI() {
    if (_isLoading || (_weather == null && _locationMessage.isEmpty)) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 10),
            Text(
              _locationMessage.isNotEmpty
                  ? _locationMessage
                  : "Fetching weather data...",
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      );
    }

    if (_weather == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _locationMessage,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => _fetchWeather(),
              child: const Text("Retry"),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      width: MediaQuery.sizeOf(context).width,
      height: MediaQuery.sizeOf(context).height,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _searchBar(),
          _locationHeader(),
          SizedBox(height: MediaQuery.sizeOf(context).height * 0.02),
          _dateTimeInfo(),
          SizedBox(height: MediaQuery.sizeOf(context).height * 0.03),
          _weatherIcon(),
          SizedBox(height: MediaQuery.sizeOf(context).height * 0.02),
          _currentTemp(),
          SizedBox(height: MediaQuery.sizeOf(context).height * 0.02),
          _extraInfo(),
          SizedBox(height: MediaQuery.sizeOf(context).height * 0.02),
          _refreshButton(),
        ],
      ),
    );
  }

  Widget _searchBar() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: "Search any location",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                filled: true,
                fillColor: Colors.white.withOpacity(0.9),
              ),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: _isLoading
                ? null
                : () {
              String city = _searchController.text.trim();
              if (city.isNotEmpty) {
                _fetchWeather(cityName: city);
                _searchController.clear();
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.grey[800],
              shape: const CircleBorder(),
              padding: const EdgeInsets.all(12),
            ),
            child: const Icon(Icons.search_rounded, color: Colors.white, size: 30),
          ),
        ],
      ),
    );
  }

  Widget _locationHeader() {
    return Text(
      _cityName ?? "Unknown location",
      style: Theme.of(context).textTheme.headlineSmall,
    );
  }

  Widget _dateTimeInfo() {
    DateTime now = _weather!.date!;
    return Column(
      children: [
        Text(
          DateFormat("h:mm a").format(now),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 5),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              DateFormat("EEEE").format(now),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Text(
              "  ${DateFormat("d.M.y").format(now)}",
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ],
    );
  }

  Widget _weatherIcon() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            image: DecorationImage(
              image: NetworkImage(
                "https://openweathermap.org/img/wn/${_weather?.weatherIcon}@2x.png",
              ),
              fit: BoxFit.contain,
            ),
          ),
        ),
        Text(
          _weather?.weatherDescription ?? "No Description",
          style: Theme.of(context).textTheme.labelLarge,
        ),
      ],
    );
  }

  Widget _currentTemp() {
    return Text(
      "${_weather?.temperature?.celsius?.toStringAsFixed(0)}° C",
      style: Theme.of(context).textTheme.headlineSmall,
    );
  }

  Widget _extraInfo() {
    return Container(
      width: 300,
      height: 100,
      decoration: BoxDecoration(
        color: Colors.grey[800],
        borderRadius: BorderRadius.circular(15),
      ),
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                "Max: ${_weather?.tempMax?.celsius?.toStringAsFixed(0)}°C",
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
              const SizedBox(width: 20),
              Text(
                "Min: ${_weather?.tempMin?.celsius?.toStringAsFixed(0)}°C",
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                "Wind: ${_weather?.windSpeed?.toStringAsFixed(0)}m/s",
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
              const SizedBox(width: 15),
              Text(
                "Humidity: ${_weather?.humidity?.toStringAsFixed(0)}%",
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _refreshButton() {
    return ElevatedButton.icon(
      onPressed: _isLoading ? null : () => _fetchWeather(),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.grey[800],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: const Icon(Icons.refresh, color: Colors.white),
      label: const Text("Refresh", style: TextStyle(color: Colors.white)),
    );
  }
}