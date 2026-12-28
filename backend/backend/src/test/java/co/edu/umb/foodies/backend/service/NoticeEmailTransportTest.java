package co.edu.umb.foodies.backend.service;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.runner.ApplicationContextRunner;
import org.springframework.jdbc.core.JdbcTemplate;
import static org.assertj.core.api.Assertions.*;
import static org.mockito.Mockito.mock;

class NoticeEmailTransportTest {
    private static final String ADDRESS="demo@example.invalid";

    @Test void onlyRetryExplicitThrottling(){
        assertThat(NoticeEmailTransport.dispatch(ADDRESS,"pqrs","",event->{
            assertThat(event.text()).doesNotContain(ADDRESS,"http");
            return SecurityEmailProvider.Delivery.ACCEPTED;
        })).isEqualTo(DeliveryEvents.Result.ACCEPTED);
        assertThat(NoticeEmailTransport.dispatch(ADDRESS,"reservation","",event->SecurityEmailProvider.Delivery.RATE_LIMITED))
            .isEqualTo(DeliveryEvents.Result.RETRYABLE);
        assertThatThrownBy(()->NoticeEmailTransport.dispatch(ADDRESS,null,"",event->SecurityEmailProvider.Delivery.UNAVAILABLE))
            .isInstanceOf(IllegalStateException.class);
    }

    @Test void enabledUnlessTurnedOffAndNeverInTests(){
        var runner=new ApplicationContextRunner().withUserConfiguration(NoticeEmailTransport.class)
            .withBean(JdbcTemplate.class,()->mock(JdbcTemplate.class))
            .withBean(BrevoSecurityEmailProvider.class,()->mock(BrevoSecurityEmailProvider.class));
        runner.run(context->assertThat(context.getBeanNamesForType(NoticeEmailTransport.class)).hasSize(1));
        runner.withPropertyValues("app.notices.email=false")
            .run(context->assertThat(context.getBeanNamesForType(NoticeEmailTransport.class)).isEmpty());
        runner.withPropertyValues("spring.profiles.active=test")
            .run(context->assertThat(context.getBeanNamesForType(NoticeEmailTransport.class)).isEmpty());
    }
}
