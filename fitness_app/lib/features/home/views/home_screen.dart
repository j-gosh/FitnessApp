import 'dart:io';

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.tabs});

  /// Programs, diet and results, in the order of the tab icons. The router
  /// passes them in so this feature doesn't import other features.
  final List<Widget> tabs;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        body: TabBarView(children: tabs),
        bottomNavigationBar: SizedBox(
          height: Platform.isIOS ? 85 : 65,
          child: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.list)),
              Tab(icon: Icon(Icons.food_bank)),
              Tab(icon: FaIcon(FontAwesomeIcons.award)),
            ],
            labelPadding: EdgeInsets.all(5),
            unselectedLabelColor: Colors.black,
            labelColor: Colors.amber,
            indicatorWeight: 2,
          ),
        ),
      ),
    );
  }
}
