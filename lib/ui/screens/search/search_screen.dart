import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../widgets/movie_search_picker.dart';

class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MovieSearchPicker(
      title: 'Search',
      isModal: false,
      onSelect: (movie) {
        context.push('/movie/${movie.id}');
      },
    );
  }
}
