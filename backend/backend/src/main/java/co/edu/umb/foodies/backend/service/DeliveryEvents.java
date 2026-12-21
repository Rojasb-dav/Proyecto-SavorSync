package co.edu.umb.foodies.backend.service;

import java.util.List;
import java.util.UUID;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.event.TransactionalEventListener;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import lombok.RequiredArgsConstructor;

/** Non-security messages. Never share the OTP pipeline or send raw content in push payloads. */
@Service
@RequiredArgsConstructor
public class DeliveryEvents {
    public enum Kind { REVIEW, BOOKING, TICKET, APPROVAL, REPORT, MODERATION, FOLLOW, PUBLICATION, LIKE, COMMENT }
    public enum Result { ACCEPTED, RETRYABLE, INVALID_DEVICE, REJECTED }
    public record Notice(UUID key, Kind kind, String recipient, String resource) {}
    public interface Channel {
        boolean allowed(Notice notice);
        Result deliver(Notice notice);
        default void invalidate(Notice notice) {}
    }
    private final ApplicationEventPublisher publisher;
    private final List<Channel> channels;

    public void queue(Kind kind,String recipient,String resource){
        if (!TransactionSynchronizationManager.isActualTransactionActive())
            throw new IllegalStateException("El aviso requiere transacción");
        publisher.publishEvent(new Notice(UUID.randomUUID(),kind,recipient,resource));
    }

    @TransactionalEventListener
    public void afterCommit(Notice notice) {
        for(Channel channel:channels){
            try{
                // Only retry explicit refusals before acceptance, with the same key.
                if(!channel.allowed(notice))continue;
                Result result=channel.deliver(notice);
                if(result==Result.RETRYABLE && channel.allowed(notice))result=channel.deliver(notice);
                if(result==Result.INVALID_DEVICE)channel.invalidate(notice);
                if(result==Result.RETRYABLE||result==Result.REJECTED)
                    org.slf4j.LoggerFactory.getLogger(getClass()).warn("Aviso no aceptado: {}",notice.kind());
            }catch(RuntimeException failure){
                org.slf4j.LoggerFactory.getLogger(getClass()).warn("Entrega sin confirmar: {}",notice.kind());
            }
        }
    }
}
