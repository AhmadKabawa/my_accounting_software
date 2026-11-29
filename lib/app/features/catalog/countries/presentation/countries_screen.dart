import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/entity/country.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/entity/country_list_query.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/cubit/countries_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/cubit/countries_list_effect.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/countries_list_config.dart';

class CountriesScreen extends StatelessWidget {
  const CountriesScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      CrudListScreen<
        Country,
        CountryListQuery,
        CountriesListCubit,
        CountriesMutatedEffect
      >(config: countriesListConfig);
}
