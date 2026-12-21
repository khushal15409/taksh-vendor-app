import '../../domain/entities/product_review.dart';

const List<ReviewedProduct> mockReviewedProducts = [
  ReviewedProduct(
    id: '1',
    name: 'Cotton Kurta Set',
    avgRating: 4.5,
    reviews: [
      Review(author: 'Priya Sharma', rating: 5, date: '15 Dec 2026', comment: 'Fabric is soft and the fit is perfect. Delivered in 3 days.'),
      Review(author: 'Anjali Verma', rating: 5, date: '09 Dec 2026', comment: 'Value for money, colour is exactly as shown.'),
      Review(author: 'Neha Gupta', rating: 4, date: '28 Nov 2026', comment: 'Good quality but slightly long for my height.'),
      Review(author: 'Ritu Singh', rating: 4, date: '21 Nov 2026', comment: 'Nice stitching. Packaging could be better.'),
    ],
  ),
  ReviewedProduct(
    id: '2',
    name: 'Bluetooth Neckband',
    avgRating: 3.7,
    reviews: [
      Review(author: 'Rohit Kumar', rating: 5, date: '12 Dec 2026', comment: 'Great bass and battery lasts two days.'),
      Review(author: 'Amit Patel', rating: 3, date: '03 Dec 2026', comment: 'Sound is fine, but the band feels a bit tight.'),
      Review(author: 'Suresh Reddy', rating: 2, date: '25 Nov 2026', comment: 'Connectivity drops now and then.'),
    ],
  ),
  ReviewedProduct(
    id: '3',
    name: 'Stainless Steel Lunch Box',
    avgRating: 4.0,
    reviews: [
      Review(author: 'Kavita Joshi', rating: 4, date: '18 Dec 2026', comment: 'Sturdy and leak proof. Easy to clean.'),
    ],
  ),
  ReviewedProduct(
    id: '4',
    name: 'Handloom Cushion Cover',
    avgRating: 4.8,
    reviews: [
      Review(author: 'Meera Nair', rating: 5, date: '16 Dec 2026', comment: 'Beautiful weave, looks premium on my sofa.'),
      Review(author: 'Sunita Rao', rating: 5, date: '10 Dec 2026', comment: 'Loved it, ordering more.'),
    ],
  ),
];
