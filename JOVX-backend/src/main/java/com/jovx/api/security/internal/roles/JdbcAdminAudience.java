package com.jovx.api.security.internal.roles;

import com.jovx.api.security.api.AdminAudience;
import java.util.List;
import java.util.UUID;
import javax.sql.DataSource;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;

/** The same rule as {@link RoleStore#effectivePermissions}, asked the other way round. */
@Component @Profile("local-postgres")
final class JdbcAdminAudience implements AdminAudience {
    private final JdbcTemplate jdbc;
    JdbcAdminAudience(DataSource source) { jdbc = new JdbcTemplate(source); }

    @Override public List<UUID> holding(String permission) {
        return jdbc.query("""
            SELECT u.id FROM users u JOIN roles r ON r.id=u.role_id
            WHERE u.status='ACTIVE' AND (
              r.\"key\"='SUPER_ADMIN'
              OR (r.\"key\"='ADMIN' AND EXISTS (
                SELECT 1 FROM role_permissions rp JOIN permissions p ON p.id=rp.permission_id
                WHERE rp.role_id=r.id AND p.\"key\"=?))
            ) ORDER BY u.id
            """, (row,i)->UUID.fromString(row.getString(1)), permission);
    }
}
