package com.jovx.api.sales.service;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;

import com.jovx.api.sales.dto.SalesDtos.SaleView;
import com.jovx.api.sales.model.SalesModels.Sale;
import java.time.Instant;
import java.util.List;

/** Makes a mocked {@link SaleViews} answer a plain receipt, as SaleService needs one to attach the stock warnings. */
final class SaleViewFixture {
  private SaleViewFixture() {}

  static void receiptsOf(SaleViews views) {
    when(views.sale(any(), any())).thenAnswer(call -> {
      Sale s = call.getArgument(0);
      return new SaleView(s.id(), Instant.EPOCH, s.storeId(), "متجر", "شريك", s.kind(), "SYP", s.grossAmount(),
          s.discountAmount(), s.netAmount(), null, s.points(), null, "بائع", List.of(), s.status(), null, null, null,
          List.of());
    });
  }
}
