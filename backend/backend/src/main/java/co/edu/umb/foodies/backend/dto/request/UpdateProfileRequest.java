package co.edu.umb.foodies.backend.dto.request;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import jakarta.validation.constraints.Size;
import lombok.Data;

@Data
@JsonIgnoreProperties("emailVerified")
public class UpdateProfileRequest {

    @jakarta.validation.constraints.Pattern(regexp = "(?s).*\\S.*")
    @Size(max = 100)
    private String fullName;

    @Size(max = 1000)
    private String bio;

    @Size(max = 20)
    private String phone;

    @jakarta.validation.constraints.Pattern(regexp = "\\S{3,50}")
    @Size(max = 50)
    private String username;

    @Size(max = 500)
    private String avatarUrl;

    private Boolean privateAccount;
}
