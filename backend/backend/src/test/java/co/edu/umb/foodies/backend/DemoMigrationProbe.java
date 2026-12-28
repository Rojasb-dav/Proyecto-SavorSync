package co.edu.umb.foodies.backend;

import org.flywaydb.core.Flyway;
import java.sql.*;

public final class DemoMigrationProbe {
    public static void main(String[] args) throws Exception {
        String secret=System.getenv("SAVORSYNC_SESSION_MYSQL_PASSWORD");
        for(String schema:new String[]{"foodies_db","foodies_db_v34_clean"}) {
            String url="jdbc:mysql://127.0.0.1:3306/"+schema+"?sslMode=DISABLED&allowPublicKeyRetrieval=true";
            var flyway=Flyway.configure().dataSource(url,"demo03",secret).baselineOnMigrate(false).load();
            var before=flyway.info().applied().length;
            if(before!=(schema.endsWith("clean")?0:6) && before!=7 && before!=8 && before!=9 && before!=10 && before!=11 && before!=12) throw new IllegalStateException();
            var n=flyway.migrate().migrationsExecuted;
            flyway.validate();
            if(n!=12-before || flyway.migrate().migrationsExecuted!=0) throw new AssertionError();
            try(var c=DriverManager.getConnection(url,"demo03",secret);var st=c.createStatement()){
                for(String q:new String[]{"SELECT COUNT(*) FROM information_schema.tables WHERE table_schema=DATABASE()",
                    "SELECT COUNT(*) FROM information_schema.referential_constraints WHERE constraint_schema=DATABASE()",
                    "SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema=DATABASE()",
                    "SELECT COUNT(*) FROM publicaciones"}){
                    try(var rs=st.executeQuery(q)){rs.next(); System.out.println("PROBE "+schema+" before="+before+" migrated="+n+" "+q+" => "+rs.getInt(1));}
                }
            }
        }
    }
}
