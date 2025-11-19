import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class Weatherscreen extends StatefulWidget {
  const Weatherscreen({super.key});

  @override
  State<Weatherscreen> createState() => _WeatherscreenState();
}

class _WeatherscreenState extends State<Weatherscreen> {
  final searchController = TextEditingController(text: "Dhaka");
  bool isLoading = false;
  String? errorMessage;
  String? cityName;

  double? temp;
  double? wind;
  int? wCode;
  String? weatherDescription;

  double? high,low;
  List<Daily> dailyData = [];
  List<Hourly> hourly = [];

  Future<({String? city,double? lat, double? lon})> geoLocation(String city) async {
    try {
      final url = Uri.parse(
          "https://geocoding-api.open-meteo.com/v1/search?name=$city&count=1&format=json");
      final res = await http.get(url);
     // print("response: ${res.body}");

      if (res.statusCode != 200) {
        throw Exception("Geocoding failed ${res.statusCode}");
      }

      final deData = jsonDecode(res.body) as Map<String, dynamic>;
      final result = (deData['results'] as List?) ?? [];
      if (result.isEmpty) {
        throw Exception("City Not Found");
      }
      final m = result.first as Map<String, dynamic>;
      final lat = (m['latitude'] as num).toDouble();
      final lon = (m['longitude'] as num).toDouble();
      final name = "${m['name']}, ${m['country']}";
      print({"lat: $lat, lon: $lon, name: $name"});

      return (city: name, lat: lat, lon: lon);
    //  print("response: ${res.body}");
    }
    catch (e) {
      throw Exception(e.toString());
    }
  }

  Future<void> fetchUsers(String city) async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final geoData = await geoLocation(city);
      final url = Uri.parse(
          "https://api.open-meteo.com/v1/forecast?"
              "latitude=${geoData.lat}&longitude=${geoData.lon}&daily=temperature_2m_max,temperature_2m_min,"
              "sunrise,sunset&hourly=temperature_2m,weather_code,wind_speed_10m&current=temperature_2m,"
              "weather_code,wind_speed_10m&timezone=auto");
      final res = await http.get(url);
      //print("weather response: ${res.body}");
      if (res.statusCode != 200)
        throw Exception("Weather fetch failed ${res.statusCode}");

      final deData = jsonDecode(res.body) as Map<String, dynamic>;
      print("weather data: $deData");
      final currentData = deData['current'] as Map<String, dynamic>;
      final currentTemp = (currentData['temperature'] as num).toDouble();
      final currentWind = (currentData['wind_speed'] as num).toDouble();
      final currentWCode = (currentData['weather_code'] as num).toInt();
      final currentDesc = currentData['weather_code'].toString();

      var hourlyMap = deData['hourly'] as Map<String, dynamic>;
      final hourlyTime = (hourlyMap['time'] as List).map((e) => DateTime.parse(e as String)).toList();
      final hourlyTemp = (hourlyMap['temperature_2m'] as List).map((e) => (e as num).toDouble()).toList();
      final hourlyCode = (hourlyMap['weather_code'] as List).map((e) => (e as num).toInt()).toList();
      final hourlyWind = (hourlyMap['wind_speed_10m'] as List).map((e) => (e as num).toDouble()).toList();

      final hourlyData = <Hourly>[];
      for (int i = 0; i < hourlyTime.length; i++) {
        hourlyData.add(
          Hourly(
            time: hourlyTime[i],
            temp: hourlyTemp[i],
            weatherCode: hourlyCode[i],
          ),
        );
      }

      setState(() {
        cityName = geoData.city;
        temp = currentTemp;
        wind = currentWind;
        wCode = currentWCode;
        weatherDescription = codeToDescription(wCode!);
        hourly = hourlyData;
      });


    }
    catch (e) {
      throw Exception(e.toString());
    }finally{
      setState(() {
        isLoading = false;
      });

    }
  }

  String codeToDescription(int code){
    switch(code){
      case 0:
        return "Clear sky";
      case 1:case 2:case 3:
      return "Mainly clear, partly cloudy, and overcast";
      case 45:case 48:
      return "Fog and depositing rime fog";
      case 51:case 53:case 55:
       return "Drizzle: Light, moderate, and dense intensity";
      case 61:case 63:case 65:
      return "Rain: Slight, moderate and heavy intensity";

      case 80:case 81:case 82:
     return "Rain showers: Slight, moderate, and violent";
      case 96:case 99:
      return "Thunderstorm with slight and heavy hail";
      default:
        return "Unknown";
    }
  }

 Object codeToIcon(int code){
    switch(code){
      case 0:
        return Icon(Icons.sunny,color: Colors.orangeAccent);
      case 1:case 2:case 3:
        return Icon(Icons.sunny_snowing,color: Colors.orange[100]);
        //return "Mainly clear, partly cloudy, and overcast";
      case 45:case 48:
        return Icon(Icons.foggy,color: Colors.grey[400]);
       // return "Fog and depositing rime fog";
      case 51:case 53:case 55:
      return Icon(Icons.cloudy_snowing,color: Colors.grey[400]);
       // return "Drizzle: Light, moderate, and dense intensity";
      case 61:case 63:case 65:
      return Icon(Icons.cloudy_snowing,color: Colors.grey[400]);
        //return "Rain: Slight, moderate and heavy intensity";

      case 80:case 81:case 82:
      return Icon(Icons.cloudy_snowing,color: Colors.grey[800]);
       // return "Rain showers: Slight, moderate, and violent";
      case 96:case 99:
      return Icon(Icons.thunderstorm,color: Colors.yellowAccent);
       // return "Thunderstorm with slight and heavy hail";
      default:
        return "Unknown";
    }
  }

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    //fetchUsers();

  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end:Alignment.bottomCenter,
            colors: [
              Colors.blue.shade200,
              Colors.blue.shade600,
              Colors.white,
            ],
          )
        ),
        child: ListView(
          children: [
              Row(
                children: [
                Expanded(child:
                TextField(
                  controller: searchController,
                  style: TextStyle(color: Colors.white),
                  onSubmitted: (value)=>fetchUsers(value),
            decoration: InputDecoration(
                labelText: "Enter city (e.g.. Dhaka)",
                labelStyle: TextStyle(color: Colors.white),
                enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide (color: Colors.white)),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide (color: Colors.blueAccent),
          ) )
                )),
                  const SizedBox(width: 8,),
                  FilledButton(onPressed: (){
                    isLoading ? null : ()=>fetchUsers( searchController.text);
                  },
                   child: const Text("Search"))
        ],
              ),
            const SizedBox(height: 16,),
            if(isLoading)
              const LinearProgressIndicator(),
            if(errorMessage!= null)
              Text(errorMessage!, style: TextStyle(color: Colors.red),),
            ],
        ),
      ),
    );
  }

}

class Hourly{
 final DateTime time;
 final double temp;
  final int weatherCode;

 Hourly({
    required this.time,
    required this.temp,
    required this.weatherCode,
  });
}

class Daily{
  final DateTime date;
  final double tMin, tMax;
  Daily({
    required this.date,
    required this.tMin,
    required this.tMax,
  });
}






