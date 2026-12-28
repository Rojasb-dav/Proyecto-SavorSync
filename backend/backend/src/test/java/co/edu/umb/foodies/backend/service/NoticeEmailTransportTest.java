package co.edu.umb.foodies.backend.service;

import org.junit.jupiter.api.Test;
import static org.assertj.core.api.Assertions.*;

class NoticeEmailTransportTest {
    @Test void onlyRetryExplicitThrottling(){
        String address="demo@example.invalid";
        assertThat(NoticeEmailTransport.dispatch(address,"pqrs",event->{
            assertThat(event.text()).doesNotContain(address,"http");
            return SecurityEmailProvider.Delivery.ACCEPTED;
        })).isEqualTo(DeliveryEvents.Result.ACCEPTED);
        assertThat(NoticeEmailTransport.dispatch(address,"reservation",event->SecurityEmailProvider.Delivery.RATE_LIMITED))
            .isEqualTo(DeliveryEvents.Result.RETRYABLE);
        assertThatThrownBy(()->NoticeEmailTransport.dispatch(address,null,event->SecurityEmailProvider.Delivery.UNAVAILABLE))
            .isInstanceOf(IllegalStateException.class);
    }
}
