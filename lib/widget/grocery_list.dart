import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shopping/data/categories.dart';
import 'package:shopping/models/grocery_item.dart';
import 'package:shopping/widget/new_item.dart';

class GroceryList extends StatefulWidget {
  const GroceryList({super.key});

  @override
  State<GroceryList> createState() => _GroceryListState();
}

class _GroceryListState extends State<GroceryList> {
  final List<GroceryItem> _groceryItems = [];
  late Future<List<GroceryItem>> _loadedItems;
  // String? _error;

  @override
  void initState() {
    //needed to load items when widget is first created
    super.initState();
    _loadedItems = _loadItems();
  }

  Future<List<GroceryItem>> _loadItems() async {
    final url = Uri.https(
      //https protocol
      'csc322-89dbc-default-rtdb.firebaseio.com', //firebase project url
      'shopping-list.json', //path to the resource
    );

    final response = await http.get(url); //gets data from the url

    if (response.statusCode >= 400) {
      throw Exception('Failed to fetch Grocery items. Please try again later.');
    }

    if (response.body == 'null') {
      return [];
    }

    final Map<String, dynamic> listData = json.decode(
      response.body,
    ); //decodes json response body to Map

    final List<GroceryItem> loadedItems = [];
    for (final item in listData.entries) {
      final category = categories.entries
          .firstWhere(
            //finds first matching entry
            (catItem) => catItem.value.title == item.value['category'],
          )
          .value;
      loadedItems.add(
        //adds new GroceryItem to the list
        GroceryItem(
          id: item.key,
          name: item.value['name'],
          quantity: item.value['quantity'],
          category: category,
        ),
      );
    }

    return loadedItems;
  }

  // throw Exception('An error occurred'); //testing error handling

  void _addItem() async {
    final newItem = await Navigator.of(
      context,
    ).push<GroceryItem>(MaterialPageRoute(builder: (ctx) => const NewItem()));
    if (newItem == null) {
      return;
    }

    setState(() {
      _groceryItems.add(newItem);
    });
  }

  void _removeItem(GroceryItem item) async {
    final index = _groceryItems.indexOf(item);

    setState(() {
      _groceryItems.remove(item);
    });

    final url = Uri.https(
      //https protocol
      'csc322-89dbc-default-rtdb.firebaseio.com', //firebase project url
      'shopping-list/${item.id}.json', //path to the resource
    );
    final reponse = await http.delete(url); //send delete request to firebase

    if (reponse.statusCode >= 400) {
      //error handling for bad response
      setState(() {
        _groceryItems.insert(index, item); //re-add item if delete fails
      });
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Groceries'),
        actions: [IconButton(onPressed: _addItem, icon: const Icon(Icons.add))],
      ),
      body: FutureBuilder(
        future: _loadedItems,
        builder: (ctx, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString()));
          }

          if (snapshot.data!.isEmpty) {
            return Center(child: Text('No items added yet.'));
          }

          return ListView.builder(
            itemCount: snapshot.data!.length,
            itemBuilder: (ctx, index) => Dismissible(
              onDismissed: (direction) {
                _removeItem(snapshot.data![index]);
              },
              key: ValueKey(snapshot.data![index].id),
              child: ListTile(
                //comes with built in list styling
                title: Text(
                  snapshot.data![index].name,
                ), // title as text becasue it needs a widget
                leading: Container(
                  width: 24,
                  height: 24, //leading - set up for square color category box
                  color: snapshot.data![index].category.color,
                ),
                trailing: Text(
                  snapshot.data![index].quantity.toString(),
                ), //tailing - at the end of the list tile
              ),
            ),
          );
        },
      ),
    );
  }
}
