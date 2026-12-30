import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/typedef.dart';
import '../../auth/data/models/registration_models.dart';
import '../../auth/domain/entities/registration.dart';
import 'salesman_call.dart';

/// Admin's answer on a provider's KYC.
enum ProviderVerification {
  pending('Pending'),
  verified('Verified'),
  rejected('Rejected');

  const ProviderVerification(this.label);
  final String label;

  static ProviderVerification of(Object? key) => values.firstWhere((v) => v.name == key, orElse: () => pending);
}

/// A service, state or city to choose from.
class ProviderOption extends Equatable {
  const ProviderOption(this.id, this.name);
  factory ProviderOption.fromApi(dynamic o) => ProviderOption(_int(o['id']), _text(o['name']));
  final int id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}

/// A provider as on the list. Texts the server does not have are empty.
class ServiceProvider extends Equatable {
  const ServiceProvider({
    required this.id,
    required this.name,
    required this.business,
    required this.mobile,
    required this.image,
    required this.pincode,
    required this.verification,
    required this.active,
    required this.createdOn,
    this.services = '',
    this.areas = const [],
  });

  factory ServiceProvider.fromApi(Map<dynamic, dynamic> p) => ServiceProvider(
        id: _int(p['id']),
        name: _text(p['name']),
        business: _text(p['business_name']),
        mobile: _text(p['mobile']),
        image: _text(p['image']),
        pincode: _text(p['pincode']),
        verification: ProviderVerification.of(p['verification']),
        active: p['is_active'] == true,
        createdOn: _text(p['created_on']),
        services: _text(p['services_label']),
        areas: [for (final a in p['areas_label'] as List? ?? const []) '$a'],
      );

  final int id;
  final String name;
  final String business;
  final String mobile;
  final String image;
  final String pincode;
  final ProviderVerification verification;
  final bool active;
  final String createdOn;

  /// 'Electrician, Plumber +2 more', and one line of pincodes per service; on the list only.
  final String services;
  final List<String> areas;

  ServiceProvider withActive(bool active) => ServiceProvider(
        id: id, name: name, business: business, mobile: mobile, image: image, pincode: pincode,
        verification: verification, active: active, createdOn: createdOn, services: services, areas: areas,
      );

  @override
  List<Object?> get props => [id, name, business, mobile, image, pincode, verification, active, createdOn, services, areas];
}

class ProviderService extends ProviderOption {
  const ProviderService(super.id, super.name, {required this.active, required this.assignable});
  final bool active;

  /// Still on the form's list; one that is not stays assigned as it is.
  final bool assignable;

  @override
  List<Object?> get props => [...super.props, active, assignable];
}

class ProviderArea extends Equatable {
  const ProviderArea(this.serviceId, this.service, this.pincodes);
  final int serviceId;
  final String service;
  final List<String> pincodes;

  @override
  List<Object?> get props => [serviceId, service, pincodes];
}

class ProviderDocument extends Equatable {
  const ProviderDocument({
    required this.id,
    required this.type,
    required this.label,
    required this.status,
    required this.number,
    required this.hasFile,
    required this.reason,
  });

  /// Null while nothing was given.
  final int? id;

  /// aadhaar, pan, address_proof, photo, other.
  final String type;
  final String label;

  /// pending, approved, rejected, or empty.
  final String status;

  /// Masked, like 'XXXX XXXX 1234'.
  final String number;
  final bool hasFile;
  final String reason;

  @override
  List<Object?> get props => [id, type, label, status, number, hasFile, reason];
}

class ProviderBank extends Equatable {
  const ProviderBank({
    required this.holder,
    required this.bank,
    required this.number,
    required this.ifsc,
    required this.hasProof,
    required this.verified,
  });
  final String holder;
  final String bank;

  /// Masked.
  final String number;
  final String ifsc;
  final bool hasProof;
  final bool verified;

  @override
  List<Object?> get props => [holder, bank, number, ifsc, hasProof, verified];
}

/// One provider opened.
class ServiceProviderDetail extends Equatable {
  const ServiceProviderDetail({
    required this.provider,
    required this.email,
    required this.bio,
    required this.address,
    required this.stateId,
    required this.state,
    required this.cityId,
    required this.city,
    required this.rejectionReason,
    required this.createdAt,
    required this.updatedAt,
    required this.services,
    required this.areas,
    required this.documents,
    required this.bank,
  });

  factory ServiceProviderDetail.fromApi(Map<dynamic, dynamic> p) {
    final bank = p['bank'];
    return ServiceProviderDetail(
      provider: ServiceProvider.fromApi(p),
      email: _text(p['email']),
      bio: _text(p['bio']),
      address: _text(p['address']),
      stateId: _idOrNull(p['state_id']),
      state: _text(p['state']),
      cityId: _idOrNull(p['city_id']),
      city: _text(p['city']),
      rejectionReason: _text(p['rejection_reason']),
      createdAt: _text(p['created_at']),
      updatedAt: _text(p['updated_at']),
      services: [
        for (final s in p['services'] as List)
          ProviderService(_int(s['id']), _text(s['name']), active: s['is_active'] == true, assignable: s['assignable'] == true),
      ],
      areas: [
        for (final a in p['areas'] as List)
          ProviderArea(_int(a['service_id']), _text(a['service']), [for (final pin in a['pincodes'] as List) '$pin']),
      ],
      documents: [
        for (final d in p['documents'] as List)
          ProviderDocument(
            id: _idOrNull(d['id']),
            type: _text(d['type']),
            label: _text(d['label']),
            status: _text(d['status']),
            number: _text(d['number']),
            hasFile: d['has_file'] == true,
            reason: _text(d['reason']),
          ),
      ],
      bank: bank is! Map
          ? null
          : ProviderBank(
              holder: _text(bank['account_holder']),
              bank: _text(bank['bank_name']),
              number: _text(bank['account_number']),
              ifsc: _text(bank['ifsc']),
              hasProof: bank['has_proof'] == true,
              verified: bank['is_verified'] == true,
            ),
    );
  }

  final ServiceProvider provider;
  final String email;
  final String bio;
  final String address;
  final int? stateId;
  final String state;
  final int? cityId;
  final String city;
  final String rejectionReason;
  final String createdAt;
  final String updatedAt;
  final List<ProviderService> services;
  final List<ProviderArea> areas;

  /// Every kind of document, also the ones not given yet.
  final List<ProviderDocument> documents;
  final ProviderBank? bank;

  @override
  List<Object?> get props => [
        provider, email, bio, address, stateId, state, cityId, city, rejectionReason, createdAt, updatedAt,
        services, areas, documents, bank,
      ];
}

/// The list's filters; null or empty is "all".
class ProviderFilter extends Equatable {
  const ProviderFilter({this.search = '', this.serviceId, this.verification, this.active});
  final String search;
  final int? serviceId;
  final ProviderVerification? verification;
  final bool? active;

  bool get isEmpty => search.isEmpty && !hasChoice;
  bool get hasChoice => serviceId != null || verification != null || active != null;

  ProviderFilter withSearch(String search) =>
      ProviderFilter(search: search, serviceId: serviceId, verification: verification, active: active);

  Map<String, dynamic> toQuery(int page) => {
        if (search.isNotEmpty) 'search': search,
        if (serviceId != null) 'service': serviceId,
        if (verification != null) 'verification': verification!.name,
        if (active != null) 'status': active! ? 'active' : 'inactive',
        'page': page,
      };

  @override
  List<Object?> get props => [search, serviceId, verification, active];
}

class ProviderPageOf extends Equatable {
  const ProviderPageOf({required this.items, required this.page, required this.lastPage, required this.total});
  final List<ServiceProvider> items;
  final int page;
  final int lastPage;
  final int total;

  @override
  List<Object?> get props => [items, page, lastPage, total];
}

class ProviderOptions extends Equatable {
  const ProviderOptions({required this.services, required this.filterServices, required this.states});

  /// Services that can be ticked on the form, and every service for the list's filter.
  final List<ProviderOption> services;
  final List<ProviderOption> filterServices;
  final List<ProviderOption> states;

  @override
  List<Object?> get props => [services, filterServices, states];
}

/// What the form needs to open; [provider] is null when adding.
class ProviderFormData extends Equatable {
  const ProviderFormData(this.options, this.provider);
  final ProviderOptions options;
  final ServiceProviderDetail? provider;

  @override
  List<Object?> get props => [options, provider];
}

/// The service providers this salesman added.
class ProviderRepository {
  const ProviderRepository(this._api);
  final ApiClient _api;

  ResultFuture<ProviderPageOf> list(ProviderFilter filter, int page) =>
      salesmanCall(() => _api.get(ApiConstants.salesmanProviders, query: filter.toQuery(page)), (body) {
        final data = body['data'] as Map;
        final pages = data['pagination'] as Map;
        return ProviderPageOf(
          items: [for (final p in data['providers'] as List) ServiceProvider.fromApi(p as Map)],
          page: _int(pages['page']),
          lastPage: _int(pages['last_page']),
          total: _int(pages['total']),
        );
      });

  ResultFuture<ProviderOptions> options() => salesmanCall(() => _api.get(ApiConstants.salesmanProviderOptions), (body) {
        List<ProviderOption> of(String key) => [for (final o in body['data'][key] as List) ProviderOption.fromApi(o)];
        return ProviderOptions(services: of('services'), filterServices: of('filter_services'), states: of('states'));
      });

  ResultFuture<List<ProviderOption>> cities(int stateId) => salesmanCall(
        () => _api.get(ApiConstants.salesmanProviderCities, query: {'state_id': stateId}),
        (body) => [for (final c in body['data']['cities'] as List) ProviderOption.fromApi(c)],
      );

  ResultFuture<ServiceProviderDetail> provider(String id) => salesmanCall(
        () => _api.get(ApiConstants.salesmanProviderOf(id)),
        (body) => ServiceProviderDetail.fromApi(body['data']['provider'] as Map),
      );

  /// The form's options, and the provider to edit.
  ResultFuture<ProviderFormData> formData(String? id) async {
    final wanted = options();
    if (id == null) return (await wanted).map((o) => ProviderFormData(o, null));
    final one = provider(id);
    final o = await wanted;
    return (await one).fold(Left.new, (p) => o.map((o) => ProviderFormData(o, p)));
  }

  /// Adds a provider, or saves the one with [id]. Answers with its id and the server's message.
  ResultFuture<(int, String)> save(String? id, {required Map<String, dynamic> fields, required Map<String, PickedDoc> files}) =>
      salesmanCall(
        () async {
          final form = FormData.fromMap(fields);
          for (final f in files.entries) {
            form.files.add(MapEntry(f.key, await MultipartFile.fromFile(f.value.path, filename: f.value.name)));
          }
          return _api.post(
            id == null ? ApiConstants.salesmanProviders : ApiConstants.salesmanProviderOf(id),
            data: form,
            timeout: ApiConstants.uploadTimeout,
          );
        },
        (body) => (_int(body['data']['id']), _text(body['message'])),
      );

  ResultFuture<String> setActive(int id, {required bool active}) => salesmanCall(
        () => _api.post(ApiConstants.salesmanProviderStatus(id), data: {'status': active ? 'active' : 'inactive'}),
        (body) => _text(body['message']),
      );

  ResultFuture<String> delete(int id) =>
      salesmanCall(() => _api.delete(ApiConstants.salesmanProviderOf(id)), (body) => _text(body['message']));

  /// The form's bank check; [providerId] files it against a provider that is already there.
  ResultFuture<VerificationResult> verifyBank({
    required String account,
    required String ifsc,
    required String name,
    String? providerId,
  }) =>
      salesmanCall(
        () => _api.post(ApiConstants.salesmanProviderVerifyBank, data: {
          'account': account,
          'ifsc': ifsc,
          'name': name,
          if (providerId != null) 'provider_id': providerId,
        }),
        (body) => VerificationResultModel.fromApi(body.cast<String, dynamic>()),
        enveloped: false,
      );

  /// A link that opens a private file for ten minutes. [document] is a document's id, or 'bank'.
  ResultFuture<String> fileLink(int id, Object document) => salesmanCall(
        () => _api.get(ApiConstants.salesmanProviderFileLink(id), query: {'document': '$document'}),
        (body) => _text(body['data']['url']),
      );
}

int _int(dynamic v) => v is int ? v : int.tryParse('$v') ?? 0;
int? _idOrNull(dynamic v) => v == null ? null : _int(v);
String _text(dynamic v) => v == null ? '' : '$v';
