import 'package:equatable/equatable.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/typedef.dart';
import 'salesman_call.dart';

/// Where a shop stands for its salesman; anything undecided is still to visit.
enum ShopBucket {
  toVisit('to_visit'),
  approved('approved'),
  rejected('rejected');

  const ShopBucket(this.key);
  final String key;

  static ShopBucket of(Object? key) => values.firstWhere((b) => b.key == key, orElse: () => toVisit);
}

/// One of the salesman's shops, as on a list.
class SalesmanShop extends Equatable {
  const SalesmanShop({
    required this.id,
    required this.name,
    required this.owner,
    required this.mobile,
    required this.address,
    required this.pincode,
    required this.addedOn,
    required this.bucket,
  });

  /// Texts the server does not have are empty.
  factory SalesmanShop.fromApi(Map<dynamic, dynamic> v) => SalesmanShop(
        id: _int(v['id']),
        name: _text(v['shop_name']),
        owner: _text(v['owner_name']),
        mobile: _text(v['mobile']),
        address: _text(v['address']),
        pincode: _text(v['pincode']),
        addedOn: _text(v['added_on']),
        bucket: ShopBucket.of(v['bucket']),
      );

  final int id;
  final String name;
  final String owner;
  final String mobile;
  final String address;
  final String pincode;
  final String addedOn;
  final ShopBucket bucket;

  /// The web list's search: shop, owner, mobile and address.
  bool matches(String text) => '$name $owner $mobile $address'.toLowerCase().contains(text.trim().toLowerCase());

  @override
  List<Object?> get props => [id, name, owner, mobile, address, pincode, addedOn, bucket];
}

class ShopPaper extends Equatable {
  const ShopPaper({required this.name, required this.number, required this.file, required this.verified});
  final String name;
  final String number;
  final String file;
  final bool verified;

  @override
  List<Object?> get props => [name, number, file, verified];
}

/// One shop opened.
class SalesmanVendor extends Equatable {
  const SalesmanVendor({
    required this.shop,
    required this.email,
    required this.area,
    required this.mapUrl,
    required this.canVerify,
    required this.approvedBy,
    required this.approvedAt,
    required this.papers,
  });
  final SalesmanShop shop;
  final String email;
  final String area;
  final String mapUrl;

  /// Nobody has decided on it yet.
  final bool canVerify;

  /// 'You', a name, or 'Admin'.
  final String approvedBy;
  final String approvedAt;
  final List<ShopPaper> papers;

  @override
  List<Object?> get props => [shop, email, area, mapUrl, canVerify, approvedBy, approvedAt, papers];
}

class SalesmanDashboard extends Equatable {
  const SalesmanDashboard({required this.name, required this.all, required this.counts, required this.latest});
  final String name;
  final int all;
  final Map<ShopBucket, int> counts;
  final List<SalesmanShop> latest;

  @override
  List<Object?> get props => [name, all, counts, latest];
}

/// The salesman's calls, with every failure turned into a [Failure] (same pattern as the other repositories).
class SalesmanRepository {
  const SalesmanRepository(this._api);
  final ApiClient _api;

  ResultFuture<SalesmanDashboard> dashboard() => _get(ApiConstants.salesmanDashboard, (data) {
        final counts = data['counts'] as Map;
        return SalesmanDashboard(
          name: _text(data['name']),
          all: _int(counts['all']),
          counts: {for (final b in ShopBucket.values) b: _int(counts[b.key])},
          latest: [for (final v in data['latest'] as List) SalesmanShop.fromApi(v as Map)],
        );
      });

  /// Every shop, newest first.
  ResultFuture<List<SalesmanShop>> vendors() => _get(
        ApiConstants.salesmanVendors,
        (data) => [for (final v in data['vendors'] as List) SalesmanShop.fromApi(v as Map)],
      );

  ResultFuture<SalesmanVendor> vendor(String id) => _get(ApiConstants.salesmanVendorOf(id), (data) {
        final v = data['vendor'] as Map;
        return SalesmanVendor(
          shop: SalesmanShop.fromApi(v),
          email: _text(v['email']),
          area: _text(v['area']),
          mapUrl: _text(v['map_url']),
          canVerify: v['can_verify'] == true,
          approvedBy: _text(v['approved_by']),
          approvedAt: _text(v['approved_at']),
          papers: [
            for (final p in v['papers'] as List)
              ShopPaper(
                name: _text(p['name']),
                number: _text(p['number']),
                file: _text(p['file']),
                verified: p['is_verified'] == true,
              ),
          ],
        );
      });

  ResultFuture<T> _get<T>(String path, T Function(Map<dynamic, dynamic> data) read) =>
      salesmanCall(() => _api.get(path), (body) => read(body['data'] as Map));
}

int _int(dynamic v) => v is int ? v : int.tryParse('$v') ?? 0;
String _text(dynamic v) => v == null ? '' : '$v';
