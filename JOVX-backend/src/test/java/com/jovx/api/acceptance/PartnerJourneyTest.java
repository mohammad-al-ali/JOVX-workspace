package com.jovx.api.acceptance;

import static com.jovx.api.security.TestPins.*;
import static org.junit.jupiter.api.Assertions.*;
import com.jovx.api.security.internal.accounts.*;
import java.net.URI;
import java.net.http.*;
import java.nio.file.*;
import java.security.*;
import java.time.*;
import java.time.temporal.ChronoUnit;
import java.util.*;
import java.util.concurrent.*;
import java.util.concurrent.atomic.AtomicInteger;
import javax.sql.DataSource;
import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.*;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.*;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.context.annotation.*;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DriverManagerDataSource;
import org.springframework.test.context.*;
import org.springframework.test.annotation.DirtiesContext;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/** Given/When/Then acceptance examples against real HTTP, Spring Security and isolated PostgreSQL.
 * No mocked repository, JWT validator, transaction, or password encoder. */
@EnabledIfEnvironmentVariable(named="JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE",matches=".+")
@SpringBootTest(webEnvironment=SpringBootTest.WebEnvironment.RANDOM_PORT)
@ActiveProfiles("local-postgres")
@DirtiesContext(classMode=DirtiesContext.ClassMode.AFTER_CLASS)
class PartnerJourneyTest {
    static final String DATABASE="jovx_partner_test_"+UUID.randomUUID().toString().replace("-","");
    static final String OPTIONS="?connectTimeout=5&socketTimeout=15&options=-c%20TimeZone=UTC";
    // Four digits after +1202555 (202-555-0120 onwards): a fifth digit is not a valid number and fails the call.
    static final AtomicInteger PHONE=new AtomicInteger(120);
    static final JsonMapper JSON=JsonMapper.builder().build();
    /** The PIN the journeys give an employee at creation; a weak PIN would be refused (see WeakPins). */
    static final String EMPLOYEE_PIN=OK_PIN_2;
    static final Instant START=Instant.now().truncatedTo(ChronoUnit.SECONDS);
    static final TestClock TIME=new TestClock();
    static com.zaxxer.hikari.HikariDataSource source;
    static JdbcTemplate server;
    static boolean created;
    static Path publicKey,privateKey;
    static final Path IMAGES=tempImages();
    static Path tempImages(){try{var d=Files.createTempDirectory("jovx-images-");d.toFile().deleteOnExit();return d;}catch(Exception e){throw new IllegalStateException(e);}}
    static final UUID CITY=UUID.randomUUID(),OTHER_CITY=UUID.randomUUID(),ADDRESS=UUID.randomUUID(),CATEGORY=UUID.randomUUID();
    @LocalServerPort int port;
    @Autowired JdbcAccountStore accounts;
    @Autowired com.jovx.api.notifications.service.NotificationDispatcher dispatcher;
    @Autowired com.jovx.api.wallets.service.LowBalanceAlerts lowBalance;
    @org.springframework.test.context.bean.override.convention.TestBean(name="identityDataSource",methodName="testDataSource") DataSource dataSource;
    @org.springframework.test.context.bean.override.convention.TestBean(name="identityClock",methodName="testClock") Clock clock;
    @org.springframework.test.context.bean.override.convention.TestBean(name="sharedCache",methodName="testCache") com.jovx.api.common.cache.SharedCache sharedCache;
    @org.springframework.test.context.bean.override.convention.TestBean(name="manifestClient",methodName="testManifests") com.jovx.api.releases.service.ManifestClient manifestClient;
    JdbcTemplate jdbc;
    final HttpClient client=HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();

    static synchronized void setup() {
        if(source!=null)return;
        try {
            String password=Files.readString(Path.of(System.getenv("JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE"))).strip();
            server=new JdbcTemplate(new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:15432/postgres"+OPTIONS,"postgres",password));
            String directory=server.queryForObject("SHOW data_directory",String.class).replace('\\','/').toLowerCase(Locale.ROOT);
            if(!directory.endsWith("/outputs/jovx/.local/postgres-native/data"))throw new IllegalStateException("Wrong PostgreSQL instance");
            if(!DATABASE.matches("jovx_partner_test_[a-f0-9]{32}"))throw new IllegalStateException("Unsafe test schema");
            server.execute("CREATE DATABASE "+DATABASE+" TEMPLATE template0 ENCODING 'UTF8' LC_COLLATE 'C' LC_CTYPE 'C'"); created=true;
            // Pooled as in production: a new connection per statement made this journey outlast the build timeout on Windows.
            source=new com.zaxxer.hikari.HikariDataSource();source.setMaximumPoolSize(24);source.setUsername("postgres");source.setPassword(password);
            source.setJdbcUrl("jdbc:postgresql://127.0.0.1:15432/"+DATABASE+OPTIONS);
            Flyway.configure().dataSource(source).cleanDisabled(true).locations("classpath:db/postgresql").load().migrate();
            var jdbc=new JdbcTemplate(source);
            jdbc.update("INSERT INTO cities(id,name) VALUES (?,?),(?,?)",CITY.toString(),"مدينة اختبار",OTHER_CITY.toString(),"مدينة ثانية");
            jdbc.update("INSERT INTO addresses(id,city_id,name) VALUES (?,?,?)",ADDRESS.toString(),CITY.toString(),"حي اختبار");
            jdbc.update("INSERT INTO categories(id,name) VALUES (?,?)",CATEGORY.toString(),"مطاعم اختبار");
            var generator=KeyPairGenerator.getInstance("RSA"); generator.initialize(2048); var keys=generator.generateKeyPair();
            publicKey=pem("PUBLIC KEY",keys.getPublic().getEncoded()); privateKey=pem("PRIVATE KEY",keys.getPrivate().getEncoded());
        } catch(Exception ex) {cleanup();throw new IllegalStateException("Acceptance infrastructure failed",ex);}
    }
    static Path pem(String type,byte[] bytes) throws Exception {
        var file=Files.createTempFile("jovx-acceptance-key-",".pem"); file.toFile().deleteOnExit();
        Files.writeString(file,"-----BEGIN "+type+"-----\n"+Base64.getMimeEncoder(64,new byte[]{'\n'}).encodeToString(bytes)+"\n-----END "+type+"-----\n"); return file;
    }
    @DynamicPropertySource static void properties(DynamicPropertyRegistry r){
        setup();
        r.add("jovx.security.jwt.public-key",()->publicKey.toUri().toString());
        r.add("jovx.security.jwt.private-key",()->privateKey.toUri().toString());
        r.add("jovx.security.jwt.issuer",()->"https://identity.jovx.test");
        r.add("jovx.security.jwt.audience",()->"jovx-api");
        r.add("jovx.storage.local-dir",()->IMAGES.toString());
        r.add("jovx.releases.ci-token",()->CI_TOKEN);r.add("jovx.releases.ci-actor-id",()->CI_ACTOR.toString());
        r.add("jovx.notifications.dispatch-enabled",()->"false");r.add("jovx.wallets.low-balance-alerts-enabled",()->"false");r.add("jovx.membership.expiry-reminders-enabled",()->"false");r.add("jovx.storage.cleanup-enabled",()->"false");
        r.add("jovx.membership.offline-code.secret-key",()->Base64.getEncoder().encodeToString(OFFLINE_KEY));
    }
    static final byte[] OFFLINE_KEY=new byte[32];static{new SecureRandom().nextBytes(OFFLINE_KEY);}
    static DataSource testDataSource(){setup();return source;}
    static Clock testClock(){return TIME;}
    /** The shared cache without Redis, so the journey also proves which writes drop the Home list. */
    static final com.jovx.api.common.cache.InMemorySharedCache CACHE=new com.jovx.api.common.cache.InMemorySharedCache();
    static com.jovx.api.common.cache.SharedCache testCache(){return CACHE;}
    static class TestClock extends Clock {
        volatile Instant instant=START;
        public ZoneId getZone(){return ZoneOffset.UTC;}
        public Clock withZone(ZoneId zone){return this;}
        public Instant instant(){return instant;}
        void advance(Duration value){instant=instant.plus(value);}
    }
    @BeforeEach void resetLimiterAndTime(){jdbc=new JdbcTemplate(dataSource);TIME.instant=START;jdbc.update("DELETE FROM identity_auth_rate_limits");
        jdbc.update("DELETE FROM role_permissions WHERE role_id IN (2,3,5,6)");
        jdbc.update("INSERT INTO role_permissions SELECT 3,id,level FROM permissions WHERE level='PARTNER'");
        jdbc.update("INSERT INTO role_permissions SELECT 6,id,level FROM permissions WHERE level='PARTNER' AND delegable_to_employee=TRUE");
    }
    @AfterAll static void cleanup(){
        if(source!=null)source.close();
        if(created && server!=null && DATABASE.matches("jovx_partner_test_[a-f0-9]{32}")){server.execute("DROP DATABASE "+DATABASE+" WITH (FORCE)");created=false;}
        for(Path path:new Path[]{publicKey,privateKey})if(path!=null)try{Files.deleteIfExists(path);}catch(Exception ignored){}
    }
    record Person(UUID id,String phone){}
    Person account(AccountRole role){
        var person=new Person(UUID.randomUUID(),String.format("+1202555%04d",PHONE.getAndIncrement()));
        accounts.create(person.id(),"Test person",person.phone(),role,OK_PIN);return person;
    }
    record Response(int status,JsonNode json,HttpHeaders headers) {
        String text(String field){return json.path(field).asString();}
        String access(){return json.path("session").path("access_token").asString();}
        String refresh(){return json.path("session").path("refresh_token").asString();}
    }
    Response call(String method,String path,Object body,String access) throws Exception {
        var builder=HttpRequest.newBuilder(URI.create("http://127.0.0.1:"+port+path)).timeout(Duration.ofSeconds(20));
        if(access!=null)builder.header("Authorization","Bearer "+access);
        if(body!=null)builder.header("Content-Type","application/json");
        builder.method(method,body==null?HttpRequest.BodyPublishers.noBody():HttpRequest.BodyPublishers.ofString(body instanceof String s?s:JSON.writeValueAsString(body)));
        var r=client.send(builder.build(),HttpResponse.BodyHandlers.ofString());
        return new Response(r.statusCode(),r.body().isBlank()?JSON.nullNode():JSON.readTree(r.body()),r.headers());
    }
    Response login(Person person) throws Exception {return login(person.phone(),OK_PIN);}
    Response login(String phone,String pin) throws Exception {return call("POST","/api/v1/auth/login",Map.of("username",phone,"password",pin),null);}
    Response refresh(String refresh) throws Exception {return call("POST","/api/v1/auth/refresh",Map.of("refresh_token",refresh),null);}
    Response session(String access) throws Exception {return call("GET","/api/v1/session",null,access);}
    String superAccess() throws Exception {var r=login(account(AccountRole.SUPER_ADMIN));assertEquals(200,r.status());return r.access();}
    Map<String,Object> registration(String phone){
        var body=new LinkedHashMap<String,Object>();
        body.put("userName","أحمد");body.put("storeName","مطعم أحمد");body.put("categoryId",CATEGORY);body.put("phone",phone);body.put("pin",OK_PIN);
        body.put("discountPercent",10);body.put("cityId",CITY);body.put("addressId",ADDRESS);
        return body;
    }
    String nextPhone(){return String.format("+1202555%04d",PHONE.getAndIncrement());}
    Response create(String access,String phone) throws Exception {return call("POST","/api/v1/admin/partners",registration(phone),access);}
    void activate(String access,Response created) throws Exception {
        assertEquals(204,call("POST","/api/v1/admin/partners/"+created.text("partnerId")+"/activate",null,access).status());
    }
    Response reference(String kind, String name, String access) throws Exception {
        return call("POST","/api/v1/reference-data/"+kind,Map.of("name",name),access);
    }
    @Test void newReferencesAreImmediatelyUsableForPendingPartnerThenExplicitActivation() throws Exception {
        String root=superAccess(), suffix=UUID.randomUUID().toString();
        var city=reference("cities","  مدينة   "+suffix+"  ",root);
        var category=reference("categories","تصنيف "+suffix,root);
        assertEquals(200,city.status());assertEquals("مدينة "+suffix,city.text("name"));
        assertEquals(200,category.status());
        var address=call("POST","/api/v1/reference-data/addresses",Map.of("cityId",city.text("id"),"name","حي جديد"),root);
        assertEquals(200,address.status());assertEquals(city.text("id"),address.text("cityId"));
        var lists=call("GET","/api/v1/reference-data",null,root).json().toString();
        assertTrue(lists.contains(city.text("id")));assertTrue(lists.contains(address.text("id")));assertTrue(lists.contains(category.text("id")));
        String phone=nextPhone();var body=registration(phone);
        body.put("cityId",city.text("id"));body.put("addressId",address.text("id"));body.put("categoryId",category.text("id"));
        var registration=call("POST","/api/v1/admin/partners",body,root);
        assertEquals(201,registration.status());assertEquals("PENDING",registration.text("status"));
        assertEquals(401,login(phone,OK_PIN).status());
        activate(root,registration);assertEquals(200,login(phone,OK_PIN).status());
    }
    @Test void referenceWritesRequireAdministrationCreateGrantAndRevocationIsImmediate() throws Exception {
        String root=superAccess();var admin=login(account(AccountRole.ADMIN));var owner=partner();
        String employeePhone=nextPhone();assertEquals(201,employee(owner,employeePhone,Set.of()).status());
        String employeeToken=login(employeePhone,EMPLOYEE_PIN).access();
        var bodies=Map.of("cities",Map.of("name","ممنوع"),"categories",Map.of("name","ممنوع"),"addresses",Map.of("name","ممنوع","cityId",CITY.toString()));
        for(var entry:bodies.entrySet()){
            String path="/api/v1/reference-data/"+entry.getKey();
            assertEquals(401,call("POST",path,entry.getValue(),null).status());
            for(String token:List.of(admin.access(),owner.access(),employeeToken))
                assertEquals(403,call("POST",path,entry.getValue(),token).status());
        }
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("partner.create")).status());
        assertEquals(200,reference("cities","إدارة "+UUID.randomUUID(),admin.access()).status());
        assertEquals(204,roleGrants(root,"ADMIN",Set.of()).status());
        assertEquals(403,reference("categories","إدارة "+UUID.randomUUID(),admin.access()).status());
    }
    @Test void duplicateReferenceRetriesReuseIdsAndNeighborhoodNamesAreScopedToCity() throws Exception {
        String root=superAccess(), name="Test "+UUID.randomUUID();
        for(String kind:List.of("cities","categories")){
            var first=reference(kind,name,root);var again=reference(kind,"  "+name.toUpperCase(Locale.ROOT).replace(" ","   ")+"  ",root);
            assertEquals(200,again.status());assertEquals(first.text("id"),again.text("id"));
            assertEquals(first.text("name"),again.text("name"));
        }
        var a=call("POST","/api/v1/reference-data/addresses",Map.of("cityId",CITY,"name",name),root);
        var duplicate=call("POST","/api/v1/reference-data/addresses",Map.of("cityId",CITY,"name","  "+name+"  "),root);
        var other=call("POST","/api/v1/reference-data/addresses",Map.of("cityId",OTHER_CITY,"name",name),root);
        assertEquals(a.text("id"),duplicate.text("id"));assertNotEquals(a.text("id"),other.text("id"));
        var body=registration(nextPhone());body.put("cityId",CITY);body.put("addressId",other.text("id"));
        assertEquals(400,call("POST","/api/v1/admin/partners",body,root).status());
        assertThrows(org.springframework.dao.DuplicateKeyException.class,()->jdbc.update("INSERT INTO addresses(id,city_id,name) VALUES (?,?,?)",UUID.randomUUID().toString(),CITY.toString(),"  "+name+"  "));
    }
    @Test void invalidReferenceInputDoesNotCreatePartialData() throws Exception {
        String root=superAccess();
        for(String kind:List.of("cities","categories")){
            int before=jdbc.queryForObject("SELECT COUNT(*) FROM "+kind,Integer.class);
            for(String name:List.of("","   ","x".repeat(201),"\u00a0"))assertEquals(400,reference(kind,name,root).status());
            assertEquals(before,jdbc.queryForObject("SELECT COUNT(*) FROM "+kind,Integer.class));
        }
        int before=jdbc.queryForObject("SELECT COUNT(*) FROM addresses",Integer.class);
        assertEquals(400,call("POST","/api/v1/reference-data/addresses",Map.of("name","حي"),root).status());
        var missing=call("POST","/api/v1/reference-data/addresses",Map.of("name","حي","cityId",UUID.randomUUID()),root);
        assertEquals(404,missing.status());assertEquals("CITY_NOT_FOUND",missing.text("code"));
        assertEquals(before,jdbc.queryForObject("SELECT COUNT(*) FROM addresses",Integer.class));
    }
    @Test void simultaneousCreatorsConvergeOnOneReferenceWithoutLosingItsId() throws Exception {
        String first=superAccess(),second=superAccess(),name="متزامن "+UUID.randomUUID();
        var gate=new CountDownLatch(1);
        try(var pool=Executors.newFixedThreadPool(2)){
            var a=pool.submit(()->{gate.await();return reference("cities",name,first);});
            var b=pool.submit(()->{gate.await();return reference("cities",name,second);});gate.countDown();
            var ra=a.get(15,TimeUnit.SECONDS);var rb=b.get(15,TimeUnit.SECONDS);
            assertEquals(200,ra.status());assertEquals(200,rb.status());assertEquals(ra.text("id"),rb.text("id"));
            assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM cities WHERE name=?",Integer.class,name));
        }
    }

    @Test void invalidNumberingPlanExplainsRegistrationFailureWithoutCreatingPartialPartnerOrLeakingCredentials() throws Exception {
        String admin=superAccess();
        int users=jdbc.queryForObject("SELECT COUNT(*) FROM users",Integer.class);
        int partners=jdbc.queryForObject("SELECT COUNT(*) FROM partner_owners",Integer.class);
        var body=registration("+963912312312");
        var rejected=call("POST","/api/v1/admin/partners",body,admin);
        assertEquals(400,rejected.status());
        assertEquals("INVALID_PHONE_NUMBER",rejected.text("code"));
        assertFalse(rejected.json().toString().contains("912312312"));
        assertFalse(rejected.json().toString().contains(OK_PIN));
        assertEquals(users,jdbc.queryForObject("SELECT COUNT(*) FROM users",Integer.class));
        assertEquals(partners,jdbc.queryForObject("SELECT COUNT(*) FROM partner_owners",Integer.class));
        var invalidLogin=login("+963912312312",OK_PIN);
        assertEquals(401,invalidLogin.status());
        assertEquals("INVALID_CREDENTIALS",invalidLogin.text("code"));
        body.put("phone",nextPhone());
        assertEquals(201,call("POST","/api/v1/admin/partners",body,admin).status());
    }
    @Test void adminCreatesPendingPartnerWhoCanOnlyLoginAfterExplicitActivation() throws Exception {
        String admin=superAccess(),phone=nextPhone();
        var created=create(admin,phone); assertEquals(201,created.status());assertEquals("PENDING",created.text("status"));
        assertFalse(created.json().toString().contains(OK_PIN));
        assertEquals(401,login(phone,OK_PIN).status());
        activate(admin,created);activate(admin,created);
        var signedIn=login(phone,OK_PIN);assertEquals(200,signedIn.status());
        assertEquals("PARTNER",signedIn.json().path("account").path("role").asString());
        var context=call("GET","/api/v1/partner/context",null,signedIn.access());
        assertEquals(200,context.status());assertEquals(created.text("partnerId"),context.text("partnerId"));
        assertEquals(1,context.json().path("stores").size());
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM partner_events WHERE partner_id=? AND action='PARTNER_ACTIVATED'",Integer.class,created.text("partnerId")));
    }
    @Test void adminNeedsCreateGrantAndTheSameGrantIncludesActivation() throws Exception {
        var admin=account(AccountRole.ADMIN);var auth=login(admin);String phone=nextPhone();
        assertEquals(403,create(auth.access(),phone).status());
        String superAdmin=superAccess();
        assertEquals(204,roleGrants(superAdmin,"ADMIN",Set.of("partner.pin.reset")).status());
        assertEquals(403,create(auth.access(),phone).status());
        assertEquals(204,roleGrants(superAdmin,"ADMIN",Set.of("partner.create")).status());
        var created=create(auth.access(),phone);assertEquals(201,created.status());activate(auth.access(),created);
        assertEquals(204,roleGrants(superAdmin,"ADMIN",Set.of()).status());
        assertEquals(403,create(auth.access(),nextPhone()).status());
    }
    @Test void allEightRequiredFieldsAndCityOwnershipAreEnforcedWithoutPartialAccounts() throws Exception {
        String admin=superAccess(),phone=nextPhone();
        for(String field:List.of("userName","storeName","categoryId","phone","pin","discountPercent","cityId","addressId")){
            var body=registration(phone);body.remove(field);
            assertEquals(400,call("POST","/api/v1/admin/partners",body,admin).status(),field);
        }
        var body=registration(phone);body.put("cityId",OTHER_CITY);
        assertEquals(400,call("POST","/api/v1/admin/partners",body,admin).status());
        assertEquals(0,jdbc.queryForObject("SELECT COUNT(*) FROM users WHERE phone_e164=?",Integer.class,phone));
    }
    @Test void duplicatePhoneAcrossRolesCannotLeaveAnOrphanPartner() throws Exception {
        String admin=superAccess();var member=account(AccountRole.MEMBER);
        int before=jdbc.queryForObject("SELECT COUNT(*) FROM partner_owners",Integer.class);
        assertEquals(409,create(admin,member.phone()).status());
        assertEquals(before,jdbc.queryForObject("SELECT COUNT(*) FROM partner_owners",Integer.class));
    }
    String insertStore(String partner,String name,String status){
        String id=UUID.randomUUID().toString();
        jdbc.update("INSERT INTO partner_stores(id,partner_id,name,category_id,city_id,address_id,status,created_at) VALUES (?,?,?,?,?,?,?,now())",
            id,partner,name,CATEGORY.toString(),CITY.toString(),ADDRESS.toString(),status);
        return id;
    }
    @Test void failedStorePersistenceRollsBackAccountAndOwner() throws Exception {
        String admin=superAccess(),phone=nextPhone();int before=jdbc.queryForObject("SELECT COUNT(*) FROM partner_owners",Integer.class);
        jdbc.execute("CREATE FUNCTION test_reject_store() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN RAISE EXCEPTION 'Injected test storage failure'; END $$");
        jdbc.execute("CREATE TRIGGER test_reject_store BEFORE INSERT ON partner_stores FOR EACH ROW EXECUTE FUNCTION test_reject_store()");
        try{assertEquals(503,create(admin,phone).status());}finally{jdbc.execute("DROP TRIGGER test_reject_store ON partner_stores");jdbc.execute("DROP FUNCTION test_reject_store()");}
        assertEquals(0,jdbc.queryForObject("SELECT COUNT(*) FROM users WHERE phone_e164=?",Integer.class,phone));
        assertEquals(before,jdbc.queryForObject("SELECT COUNT(*) FROM partner_owners",Integer.class));
    }
    @Test void ownerSeesOwnActiveStoresButNeverAnotherPartnersStore() throws Exception {
        String admin=superAccess(),phone=nextPhone();var created=create(admin,phone);activate(admin,created);
        String second=insertStore(created.text("partnerId"),"صيدلية","ACTIVE");
        insertStore(created.text("partnerId"),"موقوف","SUSPENDED");
        var other=create(admin,nextPhone());activate(admin,other);
        var context=call("GET","/api/v1/partner/context",null,login(phone,OK_PIN).access());
        assertEquals(200,context.status());assertEquals(2,context.json().path("stores").size(),"active stores only");
        assertTrue(context.json().toString().contains(second));assertFalse(context.json().toString().contains(other.text("storeId")));
    }
    @Test void newLoginRevokesOldAccessAndRefreshButNotAnotherAccount() throws Exception {
        var person=account(AccountRole.ADMIN);var other=login(account(AccountRole.ADMIN));var first=login(person);var second=login(person);
        assertEquals(401,session(first.access()).status());assertEquals(401,refresh(first.refresh()).status());
        assertEquals(200,session(second.access()).status());assertEquals(200,session(other.access()).status());
    }
    @Test void refreshRotatesAndReplayRevokesTheFamilyWithoutAffectingOtherAccounts() throws Exception {
        var auth=login(account(AccountRole.ADMIN));var other=login(account(AccountRole.ADMIN));
        var rotated=refresh(auth.refresh());assertEquals(200,rotated.status());assertNotEquals(auth.refresh(),rotated.refresh());
        assertEquals(401,refresh(auth.refresh()).status());assertEquals(401,session(rotated.access()).status());
        assertEquals(401,refresh(rotated.refresh()).status());assertEquals(200,session(other.access()).status());
        assertEquals(0,jdbc.queryForObject("SELECT COUNT(*) FROM identity_refresh_tokens WHERE token_digest=?",Integer.class,auth.refresh()));
    }
    @Test void accessLastsTwentyFourHoursAndRefreshNeverExtendsTheSevenDayDeadline() throws Exception {
        var auth=login(account(AccountRole.ADMIN));assertEquals(86400,auth.json().path("session").path("expires_in").asLong());
        TIME.advance(Duration.ofHours(24));assertEquals(401,session(auth.access()).status());
        var next=refresh(auth.refresh());assertEquals(200,next.status());
        assertEquals(auth.json().path("session").path("refresh_expires_at"),next.json().path("session").path("refresh_expires_at"));
        TIME.advance(Duration.ofDays(6));assertEquals(401,refresh(next.refresh()).status());assertEquals(401,session(next.access()).status());
    }
    @Test void accessIssuedNearRefreshDeadlineIsClampedToThatDeadline() throws Exception {
        var auth=login(account(AccountRole.ADMIN));TIME.advance(Duration.ofDays(7).minusSeconds(60));
        var renewed=refresh(auth.refresh());assertEquals(200,renewed.status());assertEquals(60,renewed.json().path("session").path("expires_in").asLong());
        TIME.advance(Duration.ofSeconds(60));assertEquals(401,session(renewed.access()).status());
    }
    @Test void wrongPinsLockAttemptsWithoutTerminatingAValidSession() throws Exception {
        var person=account(AccountRole.ADMIN);var auth=login(person);
        for(int i=0;i<4;i++)assertEquals(401,login(person.phone(),"000000").status());
        var locked=login(person.phone(),"000000");assertEquals(423,locked.status());assertTrue(locked.headers().firstValue("Retry-After").isPresent());
        assertEquals(423,login(person).status());assertEquals(200,session(auth.access()).status());
        TIME.advance(Duration.ofMinutes(15));assertEquals(200,login(person).status());
    }
    @Test void logoutIsIdempotentAndRevokesBothKindsOfToken() throws Exception {
        var auth=login(account(AccountRole.ADMIN));
        for(int i=0;i<2;i++)assertEquals(204,call("POST","/api/v1/auth/logout",Map.of("refresh_token",auth.refresh()),null).status());
        assertEquals(401,session(auth.access()).status());assertEquals(401,refresh(auth.refresh()).status());
    }
    @Test void simultaneousLoginsLeaveOnlyOneUsableSession() throws Exception {
        var person=account(AccountRole.ADMIN);var barrier=new CyclicBarrier(2);
        try(var executor=Executors.newFixedThreadPool(2)){
            Callable<Response> task=()->{barrier.await(5,TimeUnit.SECONDS);return login(person);};
            var a=executor.submit(task);var b=executor.submit(task);var first=a.get(20,TimeUnit.SECONDS);var second=b.get(20,TimeUnit.SECONDS);
            assertEquals(200,first.status());assertEquals(200,second.status());
            assertEquals(1,(session(first.access()).status()==200?1:0)+(session(second.access()).status()==200?1:0));
        }
    }
    @Test void simultaneousRefreshDetectsReplayAndDoesNotLeaveReusableTokens() throws Exception {
        var auth=login(account(AccountRole.ADMIN));var barrier=new CyclicBarrier(2);
        try(var executor=Executors.newFixedThreadPool(2)){
            Callable<Response> task=()->{barrier.await(5,TimeUnit.SECONDS);return refresh(auth.refresh());};
            var a=executor.submit(task);var b=executor.submit(task);var first=a.get(20,TimeUnit.SECONDS);var second=b.get(20,TimeUnit.SECONDS);
            assertEquals(Set.of(200,401),Set.of(first.status(),second.status()));
            var winner=first.status()==200?first:second;assertEquals(401,session(winner.access()).status());
        }
    }
    @Test void roleInjectionUnsupportedRolesAndOversizedRequestsCannotAuthenticate() throws Exception {
        var person=account(AccountRole.ADMIN);
        assertEquals(400,call("POST","/api/v1/auth/login",Map.of("username",person.phone(),"password",OK_PIN,"role","SUPER_ADMIN"),null).status());
        assertEquals(413,call("POST","/api/v1/auth/login"," ".repeat(4097),null).status());
        assertEquals(401,login(account(AccountRole.MEMBER)).status());
        assertEquals(401,login(account(AccountRole.PARTNER_EMPLOYEE)).status()); // Employee affiliation policy is intentionally not guessed.
        var auth=login(person);assertEquals(200,auth.status());assertTrue(auth.headers().firstValue("Cache-Control").orElse("").contains("no-store"));
        assertTrue(auth.headers().allValues("set-cookie").isEmpty());
    }
    @Test void requestRateLimitIsEnforcedAndRecoversAfterConfiguredWindow() throws Exception {
        for(int i=0;i<25;i++)assertEquals(401,login("not-a-phone",OK_PIN).status());
        var limited=login("not-a-phone",OK_PIN);assertEquals(429,limited.status());
        assertTrue(limited.headers().firstValue("Retry-After").isPresent());
        TIME.advance(Duration.ofMinutes(15));assertEquals(401,login("not-a-phone",OK_PIN).status());
    }
    @Test void databaseOutageIsNotReportedAsWrongPinAndDoesNotLeakSql() throws Exception {
        var person=account(AccountRole.ADMIN);
        jdbc.execute("ALTER TABLE identity_auth_rate_limits RENAME TO test_unavailable_rate_limits");
        try{
            var result=login(person);assertEquals(503,result.status());
            assertFalse(result.json().toString().contains("SELECT"));assertFalse(result.json().toString().contains(OK_PIN));
        }finally{jdbc.execute("ALTER TABLE test_unavailable_rate_limits RENAME TO identity_auth_rate_limits");}
    }
    @Test void protectedRequestDatabaseOutageIsNotMistakenForAnExpiredLogin() throws Exception {
        var auth=login(account(AccountRole.ADMIN));
        jdbc.execute("ALTER TABLE identity_sessions RENAME TO test_unavailable_sessions");
        try{assertEquals(503,session(auth.access()).status());}
        finally{jdbc.execute("ALTER TABLE test_unavailable_sessions RENAME TO identity_sessions");}
        assertEquals(200,session(auth.access()).status());
    }
    @Test void signedTokensCannotBorrowAnotherSessionOrEscalateTheStoredRole() throws Exception {
        var auth=login(account(AccountRole.ADMIN));var other=login(account(AccountRole.ADMIN));
        var original=com.nimbusds.jwt.SignedJWT.parse(auth.access()).getJWTClaimsSet();
        var otherClaims=com.nimbusds.jwt.SignedJWT.parse(other.access()).getJWTClaimsSet();
        var alterations=List.of(
            new com.nimbusds.jwt.JWTClaimsSet.Builder(original).claim("sid",otherClaims.getStringClaim("sid")).build(),
            new com.nimbusds.jwt.JWTClaimsSet.Builder(original).claim("role","SUPER_ADMIN").build(),
            new com.nimbusds.jwt.JWTClaimsSet.Builder(original).issuer("https://wrong.test").build(),
            new com.nimbusds.jwt.JWTClaimsSet.Builder(original).audience("wrong-api").build(),
            new com.nimbusds.jwt.JWTClaimsSet.Builder(original).notBeforeTime(Date.from(TIME.instant().plusSeconds(1))).build(),
            new com.nimbusds.jwt.JWTClaimsSet.Builder(original).claim("token_use","refresh").build());
        for(var claims:alterations)assertEquals(401,session(sign(claims)).status());
        var inflated=new com.nimbusds.jwt.JWTClaimsSet.Builder(original).claim("scope","partner.create ROLE_SUPER_ADMIN").build();
        assertEquals(403,create(sign(inflated),nextPhone()).status());
        assertEquals(401,session(auth.access().substring(0,auth.access().length()-12)+"bad-signature").status());
    }
    static String sign(com.nimbusds.jwt.JWTClaimsSet claims) throws Exception {
        java.security.interfaces.RSAPrivateKey key;
        try(var stream=Files.newInputStream(privateKey)){key=org.springframework.security.converter.RsaKeyConverters.pkcs8().convert(stream);}
        var jwt=new com.nimbusds.jwt.SignedJWT(new com.nimbusds.jose.JWSHeader(com.nimbusds.jose.JWSAlgorithm.RS256),claims);
        jwt.sign(new com.nimbusds.jose.crypto.RSASSASigner(key));return jwt.serialize();
    }
    @Test void replayFromAReplacedSessionCannotTerminateTheNewLogin() throws Exception {
        var person=account(AccountRole.ADMIN);var first=login(person);assertEquals(200,refresh(first.refresh()).status());
        var current=login(person);assertEquals(401,refresh(first.refresh()).status());assertEquals(200,session(current.access()).status());
    }
    @Test void refreshRacingWithNewLoginCannotResurrectThePreviousSession() throws Exception {
        var person=account(AccountRole.ADMIN);var old=login(person);var barrier=new CyclicBarrier(2);
        try(var executor=Executors.newFixedThreadPool(2)){
            var login=executor.submit(()->{barrier.await(5,TimeUnit.SECONDS);return login(person);});
            var refresh=executor.submit(()->{barrier.await(5,TimeUnit.SECONDS);return refresh(old.refresh());});
            var current=login.get(20,TimeUnit.SECONDS);var raced=refresh.get(20,TimeUnit.SECONDS);
            assertEquals(200,current.status());assertTrue(Set.of(200,401).contains(raced.status()));
            assertEquals(200,session(current.access()).status());assertEquals(401,session(old.access()).status());
            if(raced.status()==200)assertEquals(401,session(raced.access()).status());
        }
    }
    @Test void logoutRacingWithRefreshLeavesTheSessionRevoked() throws Exception {
        var old=login(account(AccountRole.ADMIN));var barrier=new CyclicBarrier(2);
        try(var executor=Executors.newFixedThreadPool(2)){
            var logout=executor.submit(()->{barrier.await(5,TimeUnit.SECONDS);return call("POST","/api/v1/auth/logout",Map.of("refresh_token",old.refresh()),null);});
            var refresh=executor.submit(()->{barrier.await(5,TimeUnit.SECONDS);return refresh(old.refresh());});
            assertEquals(204,logout.get(20,TimeUnit.SECONDS).status());var raced=refresh.get(20,TimeUnit.SECONDS);
            assertTrue(Set.of(200,401).contains(raced.status()));assertEquals(401,session(old.access()).status());
            if(raced.status()==200)assertEquals(401,session(raced.access()).status());
        }
    }
    Response roleGrants(String access,String role,Set<String> permissions) throws Exception {
        return call("PUT","/api/v1/admin/roles/"+role+"/permissions",Map.of("permissions",permissions),access);
    }
    record Partner(String access,Response created){}
    Partner partner() throws Exception {
        String admin=superAccess(),phone=nextPhone();var created=create(admin,phone);assertEquals(201,created.status());activate(admin,created);
        var auth=login(phone,OK_PIN);assertEquals(200,auth.status());return new Partner(auth.access(),created);
    }
    Map<String,Object> employeeBody(String phone,Set<String> branches,Set<String> permissions){
        var body=new LinkedHashMap<String,Object>();body.put("name","موظف اختبار");body.put("phone",phone);body.put("pin",EMPLOYEE_PIN);
        body.put("storeIds",branches);body.put("permissions",permissions);return body;
    }
    Response employee(Partner owner,String phone,Set<String> permissions) throws Exception {
        return call("POST","/api/v1/partner/employees",employeeBody(phone,Set.of(owner.created().text("storeId")),permissions),owner.access());
    }
    Response employeeGrants(String access,String user,Set<String> permissions) throws Exception {
        return call("PUT","/api/v1/partner/employees/"+user+"/permissions",Map.of("permissions",permissions),access);
    }
    Set<String> authorities(String access) throws Exception {
        var result=session(access);assertEquals(200,result.status());var values=new HashSet<String>();
        result.json().path("authorities").forEach(n->values.add(n.asString()));return values;
    }
    @Test void onlySuperAdminManagesRolesEvenWhenAdminCanCreatePartners() throws Exception {
        String root=superAccess(),admin=login(account(AccountRole.ADMIN)).access();var partner=partner();
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("partner.create")).status());
        for(String access:List.of(admin,partner.access())){
            assertEquals(403,roleGrants(access,"ADMIN",Set.of("partner.pin.reset")).status());
            assertEquals(403,call("GET","/api/v1/admin/access/catalog",null,access).status());
        }
        assertEquals(401,roleGrants(null,"ADMIN",Set.of()).status());
        var catalog=call("GET","/api/v1/admin/access/catalog",null,root);assertEquals(200,catalog.status());
        // The six of V1 and FAMILY_MEMBER of V27, listed like MEMBER (owner decision 2026-11-30).
        assertEquals(7,catalog.json().path("roles").size());
        for(var p:catalog.json().path("permissions")){
            assertFalse(p.path("name_ar").asString().isBlank());assertFalse(p.path("description_ar").asString().isBlank());
            assertTrue(Set.of("ADMIN","PARTNER","MEMBER").contains(p.path("level").asString()));
        }
    }
    @Test void rolePermissionsApplyToEveryAdminAndRevocationAffectsExistingJwts() throws Exception {
        String root=superAccess();var a=login(account(AccountRole.ADMIN));var b=login(account(AccountRole.ADMIN));
        assertEquals(403,create(a.access(),nextPhone()).status());
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("partner.create")).status());
        assertEquals(201,create(a.access(),nextPhone()).status());assertEquals(201,create(b.access(),nextPhone()).status());
        assertEquals(204,roleGrants(root,"ADMIN",Set.of()).status());
        assertEquals(403,create(a.access(),nextPhone()).status());assertEquals(403,create(b.access(),nextPhone()).status());
    }
    @Test void crossLevelUnknownAndNonDelegableRoleGrantsFailAtomically() throws Exception {
        String root=superAccess();var admin=login(account(AccountRole.ADMIN));
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("partner.create")).status());
        assertEquals(400,roleGrants(root,"ADMIN",Set.of("sale.confirm")).status());
        assertEquals(400,roleGrants(root,"ADMIN",Set.of("imaginary.permission")).status());
        assertEquals(201,create(admin.access(),nextPhone()).status());
        assertEquals(400,roleGrants(root,"PARTNER_EMPLOYEE",Set.of("employee.create")).status());
        assertEquals(409,roleGrants(root,"SUPER_ADMIN",Set.of()).status());
        assertEquals(400,roleGrants(root,"CUSTOM_ROLE",Set.of()).status());
    }
    @Test void onlySuperAdminAssignsPredefinedRolesAndOldTokensCannotSurviveRoleChange() throws Exception {
        String root=superAccess();var target=account(AccountRole.MEMBER);var admin=login(account(AccountRole.ADMIN));
        String path="/api/v1/admin/users/"+target.id()+"/role";
        assertEquals(403,call("PUT",path,Map.of("roleKey","ADMIN"),admin.access()).status());
        assertEquals(204,call("PUT",path,Map.of("roleKey","ADMIN"),root).status());
        var auth=login(target);assertEquals(200,auth.status());
        assertEquals("ADMIN",auth.json().path("account").path("role").asString());
        var member=call("PUT",path,Map.of("roleKey","MEMBER"),root);
        assertEquals(409,member.status(),"a MEMBER needs a membership record: sold, not assigned");
        assertEquals("ROLE_REQUIRES_DOMAIN_PROVISIONING",member.text("code"));
        assertEquals(204,call("PUT",path,Map.of("roleKey","SUPER_ADMIN"),root).status());
        assertEquals(401,session(auth.access()).status());assertEquals(401,refresh(auth.refresh()).status());
        assertEquals(400,call("PUT",path,Map.of("roleKey","NOT_DEFINED"),root).status());
    }
    @Test void roleAssignmentCannotDetachAPartnerOrCreateAnIndependentEmployee() throws Exception {
        String root=superAccess();var owner=partner();var admin=account(AccountRole.ADMIN);
        assertEquals(409,call("PUT","/api/v1/admin/users/"+owner.created().text("accountId")+"/role",Map.of("roleKey","ADMIN"),root).status());
        assertEquals(409,call("PUT","/api/v1/admin/users/"+admin.id()+"/role",Map.of("roleKey","PARTNER_EMPLOYEE"),root).status());
        assertEquals(200,session(owner.access()).status());
    }
    @Test void partnerCreatesActiveNamedEmployeeWithNoAutomaticPermissions() throws Exception {
        var owner=partner();String phone=nextPhone();var created=employee(owner,phone,Set.of());assertEquals(201,created.status());
        assertEquals("PARTNER_EMPLOYEE",created.text("role"));assertEquals("ACTIVE",created.text("status"));
        var auth=login(phone,EMPLOYEE_PIN);assertEquals(200,auth.status());
        assertEquals(Set.of("ROLE_PARTNER_EMPLOYEE"),authorities(auth.access()));
        assertFalse(created.json().toString().contains(EMPLOYEE_PIN));
        assertEquals(0,jdbc.queryForObject("SELECT COUNT(*) FROM user_permissions WHERE user_id=?",Integer.class,created.text("userId")));
        assertEquals("موظف اختبار",jdbc.queryForObject("SELECT name FROM users WHERE id=?",String.class,created.text("userId")));
        assertEquals(403,create(auth.access(),nextPhone()).status());
        assertEquals(403,call("GET","/api/v1/partner/context",null,auth.access()).status());
    }
    @Test void ownerExplicitlyGrantsAndRevokesEmployeeAccessWithoutChangingGlobalRole() throws Exception {
        var owner=partner();String phone=nextPhone();var created=employee(owner,phone,Set.of());
        var auth=login(phone,EMPLOYEE_PIN);int before=jdbc.queryForObject("SELECT COUNT(*) FROM role_permissions",Integer.class);
        assertEquals(204,employeeGrants(owner.access(),created.text("userId"),Set.of("sale.confirm","catalog.read")).status());
        assertTrue(authorities(auth.access()).containsAll(Set.of("sale.confirm","catalog.read")));
        assertEquals(204,employeeGrants(owner.access(),created.text("userId"),Set.of()).status());
        assertEquals(Set.of("ROLE_PARTNER_EMPLOYEE"),authorities(auth.access()));
        assertEquals(before,jdbc.queryForObject("SELECT COUNT(*) FROM role_permissions",Integer.class));
        assertEquals(403,roleGrants(owner.access(),"PARTNER_EMPLOYEE",Set.of()).status());
        assertEquals(403,employeeGrants(auth.access(),created.text("userId"),Set.of("sale.confirm")).status());
    }
    @Test void employeeNeverInheritsAnotherEmployeesGrantsOrANewRoleCeiling() throws Exception {
        var owner=partner();String a=nextPhone(),b=nextPhone();
        var first=employee(owner,a,Set.of("sale.confirm"));assertEquals(201,first.status());
        assertEquals(201,employee(owner,b,Set.of()).status());
        var authA=login(a,EMPLOYEE_PIN);var authB=login(b,EMPLOYEE_PIN);String root=superAccess();
        assertTrue(authorities(authA.access()).contains("sale.confirm"));assertFalse(authorities(authB.access()).contains("sale.confirm"));
        assertEquals(204,roleGrants(root,"PARTNER_EMPLOYEE",Set.of()).status());
        assertFalse(authorities(authA.access()).contains("sale.confirm"));
        assertEquals(204,roleGrants(root,"PARTNER_EMPLOYEE",Set.of("sale.confirm")).status());
        assertFalse(authorities(authA.access()).contains("sale.confirm"));assertFalse(authorities(authB.access()).contains("sale.confirm"));
    }
    @Test void anotherPartnerCannotChangeEmployeePermissionsOrAssignForeignStores() throws Exception {
        var owner=partner();var other=partner();var created=employee(owner,nextPhone(),Set.of("sale.confirm"));
        assertEquals(404,employeeGrants(other.access(),created.text("userId"),Set.of()).status());
        String phone=nextPhone();var body=employeeBody(phone,Set.of(owner.created().text("storeId"),other.created().text("storeId")),Set.of());
        assertEquals(400,call("POST","/api/v1/partner/employees",body,owner.access()).status());
        assertEquals(0,jdbc.queryForObject("SELECT COUNT(*) FROM users WHERE phone_e164=?",Integer.class,phone));
    }
    @Test void employeeCanWorkAcrossStoresOfTheSamePartner() throws Exception {
        var owner=partner();String store=insertStore(owner.created().text("partnerId"),"Second","ACTIVE");
        var body=employeeBody(nextPhone(),Set.of(owner.created().text("storeId"),store),Set.of("catalog.read"));
        var created=call("POST","/api/v1/partner/employees",body,owner.access());assertEquals(201,created.status());
        assertEquals(2,created.json().path("storeIds").size());
        var context=call("GET","/api/v1/partner/context",null,owner.access());
        assertTrue(context.json().toString().contains(store));
        assertTrue(context.json().toString().contains(owner.created().text("storeId")));
    }
    @Test void referenceListsSupportRegistrationButDoNotExposeUnauthenticatedOrUnprivilegedReads() throws Exception {
        assertEquals(401,call("GET","/api/v1/reference-data",null,null).status());
        var admin=login(account(AccountRole.ADMIN));
        assertEquals(403,call("GET","/api/v1/reference-data",null,admin.access()).status());
        var root=superAccess();var data=call("GET","/api/v1/reference-data",null,root);
        assertEquals(200,data.status());assertTrue(data.json().path("cities").toString().contains(CITY.toString()));
        assertTrue(data.json().path("addresses").toString().contains(ADDRESS.toString()));
        assertTrue(data.json().path("addresses").toString().contains(CITY.toString()));
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("partner.create")).status());
        assertEquals(200,call("GET","/api/v1/reference-data",null,admin.access()).status());
        assertEquals(405,call("POST","/api/v1/reference-data",Map.of("name","x"),root).status());
    }
    @Test void partnerCannotGrantAdminExclusiveUnknownOrUnavailablePermissions() throws Exception {
        var owner=partner();String root=superAccess();
        for(String key:List.of("partner.create","employee.pin.change","imaginary.permission")){
            String phone=nextPhone();assertEquals(403,employee(owner,phone,Set.of(key)).status());
            assertEquals(0,jdbc.queryForObject("SELECT COUNT(*) FROM users WHERE phone_e164=?",Integer.class,phone));
        }
        assertEquals(204,roleGrants(root,"PARTNER_EMPLOYEE",Set.of("catalog.read")).status());
        assertEquals(403,employee(owner,nextPhone(),Set.of("sale.confirm")).status());
        assertEquals(204,roleGrants(root,"PARTNER",Set.of("employee.create","employee.permissions.manage")).status());
        assertEquals(403,employee(owner,nextPhone(),Set.of("catalog.read")).status());
    }
    @Test void removingDelegatorsPermissionRemovesDelegatedAccessImmediately() throws Exception {
        var owner=partner();String phone=nextPhone();assertEquals(201,employee(owner,phone,Set.of("sale.confirm")).status());
        var auth=login(phone,EMPLOYEE_PIN);assertTrue(authorities(auth.access()).contains("sale.confirm"));
        String root=superAccess();
        assertEquals(204,roleGrants(root,"PARTNER",Set.of("employee.create","employee.permissions.manage")).status());
        assertFalse(authorities(auth.access()).contains("sale.confirm"));
        assertEquals(204,roleGrants(root,"PARTNER",Set.of("employee.create","employee.permissions.manage","sale.confirm")).status());
        assertFalse(authorities(auth.access()).contains("sale.confirm"));
    }
    @Test void employeeRequestsRequireNameStoresAndExplicitPermissionSelection() throws Exception {
        var owner=partner();String phone=nextPhone();
        for(String field:List.of("name","phone","pin","storeIds","permissions")){
            var body=employeeBody(phone,Set.of(owner.created().text("storeId")),Set.of());body.remove(field);
            assertEquals(400,call("POST","/api/v1/partner/employees",body,owner.access()).status());
        }
        var body=employeeBody(phone,Set.of(),Set.of());assertEquals(400,call("POST","/api/v1/partner/employees",body,owner.access()).status());
        body=employeeBody(phone,Set.of(owner.created().text("storeId")),Set.of());body.put("roleKey","SUPER_ADMIN");
        assertEquals(400,call("POST","/api/v1/partner/employees",body,owner.access()).status());
        assertEquals(0,jdbc.queryForObject("SELECT COUNT(*) FROM users WHERE phone_e164=?",Integer.class,phone));
    }
    @Test void failedEmployeeStoreWriteRollsBackUserAffiliationAndPermissions() throws Exception {
        var owner=partner();String phone=nextPhone();
        jdbc.execute("CREATE FUNCTION reject_employee_branch() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN RAISE EXCEPTION 'Injected test storage failure'; END $$");
        jdbc.execute("CREATE TRIGGER reject_employee_branch BEFORE INSERT ON partner_employee_stores FOR EACH ROW EXECUTE FUNCTION reject_employee_branch()");
        try{assertEquals(503,employee(owner,phone,Set.of("sale.confirm")).status());}finally{jdbc.execute("DROP TRIGGER reject_employee_branch ON partner_employee_stores");jdbc.execute("DROP FUNCTION reject_employee_branch()");}
        assertEquals(0,jdbc.queryForObject("SELECT COUNT(*) FROM users WHERE phone_e164=?",Integer.class,phone));
    }

    // ---- Partner stores after registration (decision 2026-11-19) ----
    Map<String,Object> storeBody(String name){
        var body=new LinkedHashMap<String,Object>();body.put("name",name);body.put("categoryId",CATEGORY);
        body.put("cityId",CITY);body.put("addressId",ADDRESS);body.put("addressDetails","شارع 1");body.put("contactPhone",null);
        return body;
    }
    String partnerPath(Partner p){return "/api/v1/admin/partners/"+p.created().text("partnerId");}
    List<Map<String,Object>> week(){
        var days=new ArrayList<Map<String,Object>>();
        for(int d=1;d<=7;d++){
            var day=new LinkedHashMap<String,Object>();day.put("weekday",d);
            if(d==5){day.put("closed",true);}else{day.put("closed",false);day.put("opensAt","18:00");day.put("closesAt","02:00");}
            days.add(day);
        }
        return days;
    }

    @Test void administrationListsAndReadsPartnersOnlyWithCreateOrStoreGrant() throws Exception {
        String root=superAccess();var owner=partner();var admin=login(account(AccountRole.ADMIN));
        assertEquals(403,call("GET","/api/v1/admin/partners",null,admin.access()).status());
        assertEquals(403,call("GET",partnerPath(owner),null,owner.access()).status());
        String ownerPhone=jdbc.queryForObject("SELECT phone_e164 FROM users WHERE id=?",String.class,owner.created().text("accountId"));
        var list=call("GET","/api/v1/admin/partners?q="+ownerPhone.substring(1),null,root);
        assertEquals(200,list.status());assertTrue(list.json().toString().contains(owner.created().text("partnerId")));
        assertFalse(list.json().toString().toLowerCase(Locale.ROOT).contains("pin"));
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("partner.store.manage")).status());
        var detail=call("GET",partnerPath(owner),null,admin.access());
        assertEquals(200,detail.status());assertEquals("ACTIVE",detail.text("status"));assertEquals("أحمد",detail.text("ownerName"));
        var store=detail.json().path("stores").get(0);
        assertEquals("مطاعم اختبار",store.path("categoryName").asString());
        assertEquals("حي اختبار",store.path("addressName").asString());
        assertEquals(404,call("GET","/api/v1/admin/partners/"+UUID.randomUUID(),null,root).status());
    }
    @Test void minimumDiscountIsAdministrationCreateOnlyAndValidated() throws Exception {
        String root=superAccess();var owner=partner();var admin=login(account(AccountRole.ADMIN));String path=partnerPath(owner)+"/discount";
        assertEquals(403,call("PUT",path,Map.of("discountPercent",12),owner.access()).status());
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("partner.store.manage")).status());
        assertEquals(403,call("PUT",path,Map.of("discountPercent",12),admin.access()).status());
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("partner.create")).status());
        assertEquals(204,call("PUT",path,Map.of("discountPercent",12.5),admin.access()).status());
        for(String bad:List.of("-1","101","1.234"))assertEquals(400,call("PUT",path,"{\"discountPercent\":"+bad+"}",root).status());
        assertEquals(0,new java.math.BigDecimal("12.50").compareTo(new java.math.BigDecimal(
            call("GET","/api/v1/partner/context",null,owner.access()).json().path("minimumDiscountPercent").asString())));
    }
    @Test void storesAreManagedWithTheStoreGrantOrByTheOwnerWithoutTouchingLogin() throws Exception {
        String root=superAccess();var owner=partner();var other=partner();var admin=login(account(AccountRole.ADMIN));
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("partner.create")).status());
        assertEquals(403,call("POST",partnerPath(owner)+"/stores",storeBody("متجر الإدارة"),admin.access()).status(),"partner.create alone does not manage stores");
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("partner.store.manage")).status());
        var byAdmin=call("POST",partnerPath(owner)+"/stores",storeBody("صيدلية الإدارة"),admin.access());
        assertEquals(201,byAdmin.status());assertEquals("ACTIVE",byAdmin.text("status"));
        var own=call("POST","/api/v1/partner/stores",storeBody("مقهى الشريك"),owner.access());
        assertEquals(201,own.status());
        var context=call("GET","/api/v1/partner/context",null,owner.access()).json().toString();
        assertTrue(context.contains(byAdmin.text("storeId")));assertTrue(context.contains(own.text("storeId")));
        String phone=jdbc.queryForObject("SELECT phone_e164 FROM users WHERE id=?",String.class,owner.created().text("accountId"));
        var edit=storeBody("مقهى جديد");edit.put("contactPhone",phone);edit.put("latitude",36.5);edit.put("longitude",40.75);
        edit.put("description","قهوة مختصة");
        String ownPath="/api/v1/partner/stores/"+own.text("storeId");
        assertEquals(204,call("PUT",ownPath,edit,owner.access()).status());
        var saved=jdbc.queryForMap("SELECT name,contact_phone,latitude,description FROM partner_stores WHERE id=?",own.text("storeId"));
        assertEquals("مقهى جديد",saved.get("name"));assertEquals(phone,saved.get("contact_phone"));
        assertEquals(0,new java.math.BigDecimal("36.5").compareTo((java.math.BigDecimal)saved.get("latitude")));
        edit.put("contactPhone",null);
        assertEquals(204,call("PUT",partnerPath(owner)+"/stores/"+own.text("storeId"),edit,root).status());
        assertNull(jdbc.queryForObject("SELECT contact_phone FROM partner_stores WHERE id=?",String.class,own.text("storeId")));
        assertEquals(phone,jdbc.queryForObject("SELECT phone_e164 FROM users WHERE id=?",String.class,owner.created().text("accountId")));
        var half=storeBody("x");half.put("latitude",36.5);
        var invalidPoint=call("PUT",ownPath,half,owner.access());
        assertEquals(400,invalidPoint.status());assertEquals("INVALID_MAP_POINT",invalidPoint.text("code"));
        var wrongCity=storeBody("x");wrongCity.put("cityId",OTHER_CITY);
        assertEquals(400,call("PUT",ownPath,wrongCity,owner.access()).status());
        var wrongCategory=storeBody("x");wrongCategory.put("categoryId",UUID.randomUUID());
        assertEquals(400,call("PUT",ownPath,wrongCategory,owner.access()).status());
        assertEquals(404,call("PUT",ownPath,edit,other.access()).status());
        assertEquals(404,call("PUT",partnerPath(other)+"/stores/"+own.text("storeId"),edit,root).status());
        assertEquals(404,call("PUT",partnerPath(other)+"/stores/"+own.text("storeId")+"/status",Map.of("status","SUSPENDED"),root).status());
        assertEquals(400,call("PUT",ownPath+"/status",Map.of("status","DELETED"),owner.access()).status());
    }
    @Test void storeAddedWhilePendingIsActivatedWithThePartner() throws Exception {
        String root=superAccess(),phone=nextPhone();var created=create(root,phone);
        var extra=call("POST","/api/v1/admin/partners/"+created.text("partnerId")+"/stores",storeBody("متجر ثان"),root);
        assertEquals(201,extra.status());assertEquals("PENDING",extra.text("status"));
        var early=call("PUT","/api/v1/admin/partners/"+created.text("partnerId")+"/stores/"+extra.text("storeId")+"/status",Map.of("status","SUSPENDED"),root);
        assertEquals(409,early.status());assertEquals("STORE_PENDING_ACTIVATION",early.text("code"));
        activate(root,created);
        var context=call("GET","/api/v1/partner/context",null,login(phone,OK_PIN).access());
        assertEquals(2,context.json().path("stores").size());
    }
    @Test void suspendingEveryStoreBlocksItsEmployeesButTheOwnerStillLogsIn() throws Exception {
        var owner=partner();String phone=nextPhone();assertEquals(201,employee(owner,phone,Set.of()).status());
        var worker=login(phone,EMPLOYEE_PIN);assertEquals(200,worker.status());
        String status="/api/v1/partner/stores/"+owner.created().text("storeId")+"/status";
        assertEquals(204,call("PUT",status,Map.of("status","SUSPENDED"),owner.access()).status());
        assertEquals(204,call("PUT",status,Map.of("status","SUSPENDED"),owner.access()).status());
        assertEquals(401,session(worker.access()).status());assertEquals(401,login(phone,EMPLOYEE_PIN).status());
        assertEquals(200,session(owner.access()).status());
        String ownerPhone=jdbc.queryForObject("SELECT phone_e164 FROM users WHERE id=?",String.class,owner.created().text("accountId"));
        var again=login(ownerPhone,OK_PIN);assertEquals(200,again.status(),"an active partner may log in with every store suspended");
        assertEquals(0,call("GET","/api/v1/partner/context",null,again.access()).json().path("stores").size());
        assertEquals(204,call("PUT",status,Map.of("status","ACTIVE"),again.access()).status());
        assertEquals(200,login(phone,EMPLOYEE_PIN).status());
    }
    @Test void weeklyHoursAllowOvernightAndRejectAnIncompleteWeek() throws Exception {
        String root=superAccess();var owner=partner();var other=partner();
        String path="/api/v1/partner/stores/"+owner.created().text("storeId")+"/hours";
        assertEquals(204,call("PUT",path,Map.of("days",week()),owner.access()).status());
        var hours=call("GET","/api/v1/partner/profile",null,owner.access()).json().path("stores").get(0).path("hours");
        assertEquals(7,hours.size());assertTrue(hours.get(4).path("closed").asBoolean());
        assertEquals("02:00",hours.get(0).path("closesAt").asString().substring(0,5),"overnight hours are kept");
        var six=week();six.remove(6);
        assertEquals(400,call("PUT",path,Map.of("days",six),owner.access()).status());
        var duplicate=week();duplicate.get(6).put("weekday",1);
        assertEquals("INVALID_STORE_HOURS",call("PUT",path,Map.of("days",duplicate),owner.access()).text("code"));
        var openWithoutTimes=week();openWithoutTimes.get(0).remove("closesAt");
        assertEquals(400,call("PUT",path,Map.of("days",openWithoutTimes),owner.access()).status());
        var closedWithTimes=week();closedWithTimes.get(4).put("opensAt","09:00");
        assertEquals(400,call("PUT",path,Map.of("days",closedWithTimes),owner.access()).status());
        var badTime=week();badTime.get(0).put("opensAt","25:00");
        assertEquals(400,call("PUT",path,Map.of("days",badTime),owner.access()).status());
        assertEquals(404,call("PUT",path,Map.of("days",week()),other.access()).status());
        assertEquals(204,call("PUT",partnerPath(owner)+"/stores/"+owner.created().text("storeId")+"/hours",Map.of("days",week()),root).status());
        var listed=call("GET","/api/v1/public/partners",null,null).json();
        boolean found=false;
        for(var store:listed)if(store.path("id").asString().equals(owner.created().text("storeId"))){found=true;assertEquals(7,store.path("hours").size());}
        assertTrue(found);
    }
    @Test void partnerChangesOwnPinWithCurrentPinAndEveryOldTokenStops() throws Exception {
        String root=superAccess(),phone=nextPhone();var created=create(root,phone);activate(root,created);
        var auth=login(phone,OK_PIN);String path="/api/v1/account/pin";
        var wrong=call("PUT",path,Map.of("currentPin",OK_PIN_6,"newPin",OK_PIN_5),auth.access());
        assertEquals(400,wrong.status());assertEquals("CURRENT_PIN_INCORRECT",wrong.text("code"));
        assertEquals(200,session(auth.access()).status());
        var same=call("PUT",path,Map.of("currentPin",OK_PIN,"newPin",OK_PIN),auth.access());
        assertEquals(400,same.status());assertEquals("PIN_UNCHANGED",same.text("code"));
        assertEquals(400,call("PUT",path,Map.of("currentPin",OK_PIN,"newPin","12345"),auth.access()).status());
        assertEquals(204,call("PUT",path,Map.of("currentPin",OK_PIN,"newPin",OK_PIN_3),auth.access()).status());
        assertEquals(401,session(auth.access()).status());assertEquals(401,refresh(auth.refresh()).status());
        assertEquals(401,login(phone,OK_PIN).status());assertEquals(200,login(phone,OK_PIN_3).status());
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM identity_auth_events WHERE action='PIN_CHANGED' AND account_id=?",Integer.class,created.text("accountId")));
    }
    @Test void administrationResetsAForgottenPartnerPinOnlyWithTheResetGrant() throws Exception {
        String root=superAccess();var owner=partner();var admin=login(account(AccountRole.ADMIN));
        String path=partnerPath(owner)+"/pin",account=owner.created().text("accountId");
        String phone=jdbc.queryForObject("SELECT phone_e164 FROM users WHERE id=?",String.class,account);
        assertEquals(403,call("PUT",path,Map.of("pin",OK_PIN_4),owner.access()).status());
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("partner.create","partner.store.manage")).status());
        assertEquals(403,call("PUT",path,Map.of("pin",OK_PIN_4),admin.access()).status(),"partner.create does not imply reset");
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("partner.pin.reset")).status());
        assertEquals(400,call("PUT",path,Map.of("pin","12345"),admin.access()).status());
        assertEquals(404,call("PUT","/api/v1/admin/partners/"+UUID.randomUUID()+"/pin",Map.of("pin",OK_PIN_4),root).status());
        var done=call("PUT",path,Map.of("pin",OK_PIN_4),admin.access());
        assertEquals(204,done.status());assertFalse(String.valueOf(done.json()).contains(OK_PIN_4));
        assertEquals(401,session(owner.access()).status(),"reset ends every session");
        assertEquals(401,login(phone,OK_PIN).status());assertEquals(200,login(phone,OK_PIN_4).status());
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM partner_events WHERE action='PIN_RESET' AND partner_id=?",Integer.class,owner.created().text("partnerId")));
    }
    @Test void onlyPartnerAccountsUseOwnPinChange() throws Exception {
        String root=superAccess();var owner=partner();String phone=nextPhone();employee(owner,phone,Set.of());
        var body=Map.of("currentPin",EMPLOYEE_PIN,"newPin",OK_PIN_8);
        assertEquals(403,call("PUT","/api/v1/account/pin",body,login(phone,EMPLOYEE_PIN).access()).status());
        assertEquals(403,call("PUT","/api/v1/account/pin",Map.of("currentPin",OK_PIN,"newPin",OK_PIN_8),root).status());
        assertEquals(401,call("PUT","/api/v1/account/pin",body,null).status());
    }
    @Test void aMemberChangesTheOwnPinWithTheCurrentOneAndKeepsThePrintedCode() throws Exception {
        String root=superAccess();var m=claimedMember(root,plan(root,"تغيير الرمز "+UUID.randomUUID(),6,true));
        var auth=login(m.phone(),OK_PIN);String path="/api/v1/account/pin";
        var wrong=call("PUT",path,Map.of("currentPin",OK_PIN_6,"newPin",OK_PIN_5),auth.access());
        assertEquals(400,wrong.status());assertEquals("CURRENT_PIN_INCORRECT",wrong.text("code"));
        assertEquals("PIN_UNCHANGED",call("PUT",path,Map.of("currentPin",OK_PIN,"newPin",OK_PIN),auth.access()).text("code"));
        assertEquals(204,call("PUT",path,Map.of("currentPin",OK_PIN,"newPin",OK_PIN_3),auth.access()).status());
        assertEquals(401,session(auth.access()).status());assertEquals(401,refresh(auth.refresh()).status());
        assertEquals(401,login(m.phone(),OK_PIN).status());assertEquals(200,login(m.phone(),OK_PIN_3).status());
        assertEquals(1,authEvents(m.id(),"PIN_CHANGED"));
        assertEquals(200,resetPin(m.phone(),m.recoveryCode(),OK_PIN_2).status(),"the printed code still resets the PIN");
    }
    @Test void ownerSuspendsReactivatesAndChangesEmployeePin() throws Exception {
        var owner=partner();var other=partner();String phone=nextPhone();
        var created=employee(owner,phone,Set.of("sale.confirm"));String user=created.text("userId");
        var list=call("GET","/api/v1/partner/employees",null,owner.access());
        assertEquals(200,list.status());assertEquals(1,list.json().size());
        var view=list.json().get(0);assertEquals("ACTIVE",view.path("status").asString());assertEquals("موظف اختبار",view.path("name").asString());
        assertTrue(view.path("permissions").toString().contains("sale.confirm"));assertFalse(list.json().toString().contains(EMPLOYEE_PIN));
        assertEquals(0,call("GET","/api/v1/partner/employees",null,other.access()).json().size());
        var worker=login(phone,EMPLOYEE_PIN);String base="/api/v1/partner/employees/"+user;
        assertEquals(403,call("PUT",base+"/status",Map.of("status","SUSPENDED"),worker.access()).status());
        assertEquals(404,call("PUT",base+"/status",Map.of("status","SUSPENDED"),other.access()).status());
        assertEquals(204,call("PUT",base+"/status",Map.of("status","SUSPENDED"),owner.access()).status());
        assertEquals(401,session(worker.access()).status());assertEquals(401,login(phone,EMPLOYEE_PIN).status());
        assertEquals("SUSPENDED",call("GET","/api/v1/partner/employees",null,owner.access()).json().get(0).path("status").asString());
        assertEquals(204,call("PUT",base+"/status",Map.of("status","ACTIVE"),owner.access()).status());
        assertEquals(401,session(worker.access()).status());
        worker=login(phone,EMPLOYEE_PIN);assertEquals(200,worker.status());
        assertEquals(404,call("PUT",base+"/pin",Map.of("pin",OK_PIN_7),other.access()).status());
        assertEquals(400,call("PUT",base+"/pin",Map.of("pin","55566"),owner.access()).status());
        assertEquals(204,call("PUT",base+"/pin",Map.of("pin",OK_PIN_7),owner.access()).status());
        assertEquals(401,session(worker.access()).status());assertEquals(401,login(phone,EMPLOYEE_PIN).status());
        assertEquals(200,login(phone,OK_PIN_7).status());
    }
    @Test void ownerReassignsEmployeeStoresAcrossOwnStoresOnly() throws Exception {
        var owner=partner();var other=partner();String phone=nextPhone();String user=employee(owner,phone,Set.of()).text("userId");
        var second=call("POST","/api/v1/partner/stores",storeBody("متجر آخر"),owner.access());
        String base="/api/v1/partner/employees/"+user+"/stores";
        assertEquals(204,call("PUT",base,Map.of("storeIds",Set.of(second.text("storeId"))),owner.access()).status());
        assertEquals(List.of(second.text("storeId")),jdbc.queryForList("SELECT store_id FROM partner_employee_stores WHERE user_id=?",String.class,user));
        assertEquals(400,call("PUT",base,Map.of("storeIds",Set.of(other.created().text("storeId"))),owner.access()).status());
        assertEquals(400,call("PUT",base,Map.of("storeIds",Set.of()),owner.access()).status());
        assertEquals(List.of(second.text("storeId")),jdbc.queryForList("SELECT store_id FROM partner_employee_stores WHERE user_id=?",String.class,user));
        assertEquals(200,login(phone,EMPLOYEE_PIN).status());
    }

    // ---- App releases and in-app update policy (approved 2026-11-17) ----
    static volatile Optional<com.jovx.api.releases.model.ReleaseModels.ReleaseManifest> MANIFEST=Optional.empty();
    static com.jovx.api.releases.service.ManifestClient testManifests(){return (app,platform)->MANIFEST;}
    static void manifest(int build){
        MANIFEST=Optional.of(new com.jovx.api.releases.model.ReleaseModels.ReleaseManifest(
            com.jovx.api.releases.model.ReleaseModels.AppKind.MEMBER,com.jovx.api.releases.model.ReleaseModels.Platform.ANDROID,
            "0.18."+build,build,"https://github.com/o/jovx-releases/releases/download/member-"+build+"/app.apk",
            "c".repeat(64),4_000_000L,"ملاحظات "+build,"abc1234"));
    }
    void resetReleases(){
        jdbc.update("DELETE FROM app_release_events");jdbc.update("DELETE FROM app_releases");
        jdbc.update("UPDATE app_update_settings SET min_supported_build=0");MANIFEST=Optional.empty();
    }
    Response check(int build) throws Exception {return call("GET","/api/v1/app-updates?app=member&platform=android&build="+build,null,null);}
    String importBuild(String access,int build) throws Exception {
        manifest(build);var r=call("POST","/api/v1/admin/app-releases/member/import",null,access);
        assertEquals(200,r.status());assertEquals("DRAFT",r.text("status"));return r.text("id");
    }
    Response releaseAction(String access,String id,String action) throws Exception {
        return call("POST","/api/v1/admin/app-releases/releases/"+id+"/"+action,null,access);
    }
    Response releasePolicy(String access,String id,String mode,String requiredAfter) throws Exception {
        var body=new LinkedHashMap<String,Object>();body.put("mode",mode);body.put("requiredAfter",requiredAfter);
        return call("PUT","/api/v1/admin/app-releases/releases/"+id+"/policy",body,access);
    }

    @Test void publicUpdateCheckFollowsTheAdministrationPolicy() throws Exception {
        resetReleases();String root=superAccess();
        assertEquals("NONE",check(100).text("action"));
        String id=importBuild(root,101);
        assertEquals("NONE",check(100).text("action"),"drafts are never offered");
        assertEquals(204,releaseAction(root,id,"publish").status());
        var optional=check(100);
        assertEquals("OPTIONAL",optional.text("action"));assertEquals(101,optional.json().path("latestBuildNumber").asInt());
        assertEquals("c".repeat(64),optional.text("sha256"));
        assertEquals("NONE",check(101).text("action"));

        String deadline=START.plus(Duration.ofDays(2)).toString();
        assertEquals(204,releasePolicy(root,id,"OPTIONAL",deadline).status());
        assertEquals("OPTIONAL",check(100).text("action"));assertFalse(check(100).text("requiredAfter").isBlank());
        TIME.advance(Duration.ofDays(3));
        assertEquals("REQUIRED",check(100).text("action"),"deadline passed");
        TIME.instant=START;

        assertEquals(204,releasePolicy(root,id,"REQUIRED",null).status());
        assertEquals("REQUIRED",check(100).text("action"));
        assertEquals(400,releasePolicy(root,id,"REQUIRED",deadline).status());
    }
    @Test void minimumSupportedBuildForcesOlderAppsAndCannotOutrunPublishedBuilds() throws Exception {
        resetReleases();String root=superAccess();
        String id=importBuild(root,201);releaseAction(root,id,"publish");
        var tooHigh=call("PUT","/api/v1/admin/app-releases/member/min-supported",Map.of("minSupportedBuild",202),root);
        assertEquals(409,tooHigh.status());assertEquals("MIN_BUILD_NOT_PUBLISHED",tooHigh.text("code"));
        assertEquals(204,call("PUT","/api/v1/admin/app-releases/member/min-supported",Map.of("minSupportedBuild",201),root).status());
        assertEquals("REQUIRED",check(200).text("action"));
        var blocked=releaseAction(root,id,"withdraw");
        assertEquals(409,blocked.status());assertEquals("LOWER_MIN_SUPPORTED_FIRST",blocked.text("code"));
        call("PUT","/api/v1/admin/app-releases/member/min-supported",Map.of("minSupportedBuild",0),root);
        assertEquals(204,releaseAction(root,id,"withdraw").status());
        assertEquals("NONE",check(200).text("action"),"withdrawn builds are no longer offered");
        assertEquals(409,releaseAction(root,id,"publish").status());
    }
    @Test void importIsIdempotentAndManifestStateIsVisible() throws Exception {
        resetReleases();String root=superAccess();
        var missing=call("GET","/api/v1/admin/app-releases/member/manifest",null,root);
        assertEquals(503,missing.status());assertEquals("MANIFEST_NOT_CONFIGURED",missing.text("code"));
        manifest(301);
        var view=call("GET","/api/v1/admin/app-releases/member/manifest",null,root);
        assertEquals(301,view.json().path("buildNumber").asInt());assertFalse(view.json().path("imported").asBoolean());
        String first=importBuild(root,301),second=importBuild(root,301);
        assertEquals(first,second);
        assertTrue(call("GET","/api/v1/admin/app-releases/member/manifest",null,root).json().path("imported").asBoolean());
        var overview=call("GET","/api/v1/admin/app-releases/member",null,root);
        assertEquals(1,overview.json().path("releases").size());
    }
    @Test void onlySuperAdminOrGrantedAdminManagesReleases() throws Exception {
        resetReleases();String root=superAccess();var admin=login(account(AccountRole.ADMIN));var owner=partner();
        manifest(401);
        for(String token:List.of(admin.access(),owner.access()))
            assertEquals(403,call("POST","/api/v1/admin/app-releases/member/import",null,token).status());
        assertEquals(401,call("POST","/api/v1/admin/app-releases/member/import",null,null).status());
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("partner.create")).status());
        assertEquals(403,call("GET","/api/v1/admin/app-releases/member",null,admin.access()).status());
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("app.release.manage")).status());
        String id=importBuild(admin.access(),401);
        assertEquals(204,releaseAction(admin.access(),id,"publish").status());
        assertEquals(400,call("GET","/api/v1/app-updates?app=shop&platform=android&build=1",null,null).status());
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM app_release_events WHERE action='RELEASE_PUBLISHED'",Integer.class));
    }

    // ---- Release pipeline: token-only publish of the current manifest (owner decision 2026-11-24) ----
    static final String CI_TOKEN="t".repeat(40);
    static final UUID CI_ACTOR=UUID.randomUUID();
    Response ciPublish(String app,String token) throws Exception {
        var builder=HttpRequest.newBuilder(URI.create("http://127.0.0.1:"+port+"/api/v1/ci/app-releases/"+app+"/publish")).timeout(Duration.ofSeconds(20));
        if(token!=null)builder.header("X-Jovx-Release-Token",token);
        var r=client.send(builder.POST(HttpRequest.BodyPublishers.noBody()).build(),HttpResponse.BodyHandlers.ofString());
        return new Response(r.statusCode(),r.body().isBlank()?JSON.nullNode():JSON.readTree(r.body()),r.headers());
    }
    @Test void pipelinePublishesOnlyTheCurrentManifestAsOptionalAndNeverRevivesAWithdrawnBuild() throws Exception {
        resetReleases();
        if(jdbc.queryForObject("SELECT COUNT(*) FROM users WHERE id=?",Integer.class,CI_ACTOR.toString())==0)
            accounts.create(CI_ACTOR,"Release pipeline",nextPhone(),AccountRole.ADMIN,OK_PIN);
        manifest(301);
        for(String bad:new String[]{null,"","wrong","t".repeat(39),CI_TOKEN+"t"}){
            var refused=ciPublish("member",bad);
            assertEquals(403,refused.status());assertEquals("CI_TOKEN_REJECTED",refused.text("code"));
        }
        assertEquals(0,jdbc.queryForObject("SELECT COUNT(*) FROM app_releases",Integer.class),"a refused call imports nothing");
        assertEquals(400,ciPublish("courier",CI_TOKEN).status());

        var published=ciPublish("member",CI_TOKEN);
        assertEquals(200,published.status(),published.json().toString());
        assertEquals("PUBLISHED",published.text("status"));assertEquals(301,published.json().path("buildNumber").asInt());
        assertEquals("OPTIONAL",published.text("mode"),"the pipeline can never force an update");
        assertEquals("OPTIONAL",check(300).text("action"));assertEquals("NONE",check(301).text("action"));
        var again=ciPublish("member",CI_TOKEN);
        assertEquals(200,again.status());assertEquals(published.text("id"),again.text("id"),"retry is idempotent");
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM app_release_events WHERE action='RELEASE_PUBLISHED_BY_CI'",Integer.class));
        assertEquals(CI_ACTOR.toString(),jdbc.queryForObject("SELECT created_by FROM app_releases WHERE build_number=301",String.class).strip());

        String root=superAccess();
        assertEquals(204,releaseAction(root,published.text("id"),"withdraw").status());
        var revived=ciPublish("member",CI_TOKEN);
        assertEquals(409,revived.status());assertEquals("RELEASE_WITHDRAWN",revived.text("code"));
        assertEquals("NONE",check(300).text("action"));

        MANIFEST=Optional.empty();
        assertEquals(503,ciPublish("member",CI_TOKEN).status(),"no manifest source: nothing to publish");
        assertEquals(401,call("GET","/api/v1/admin/app-releases/member",null,CI_TOKEN).status(),"the pipeline secret is not a session");
    }

    // ---- membership foundation (plan decisions 43-57) ----
    String plan(String access,String name,int months,boolean active) throws Exception {
        var r=call("POST","/api/v1/admin/membership-plans",Map.of("name",name,"priceAmount",1900,"currency","SYP",
            "durationMonths",months,"familySlots",5,"active",active),access);
        assertEquals(201,r.status(),r.json().toString());return r.text("id");
    }
    String stockCard(String access) throws Exception {
        String code="JVXC-"+UUID.randomUUID().toString().replace("-","").substring(0,16).toUpperCase(Locale.ROOT);
        var r=call("POST","/api/v1/admin/member-cards/batches",Map.of("batchLabel","دفعة اختبار","codes",List.of(code)),access);
        assertEquals(200,r.status());assertEquals(1,r.json().path("added").asInt());return code;
    }
    Response sell(String access,UUID request,String phone,String code,String planId) throws Exception {
        return sell(access,request,phone,code,planId,printedRecovery(code));
    }
    Response sell(String access,UUID request,String phone,String code,String planId,String recovery) throws Exception {
        var body=new HashMap<String,Object>(Map.of("requestId",request,"name","عضو اختبار","phone",phone,"cardCode",code,
            "planId",planId,"payment",Map.of("method","CASH","reference","إيصال 7")));
        if(recovery!=null)body.put("recoveryCode",recovery);
        return call("POST","/api/v1/admin/members",body,access);
    }
    /** The recovery code printed with a test card: fixed per card, so a retried sale types the same one. */
    static String printedRecovery(String cardCode) {
        String p="AAAAAAAAAAAA"+cardCode.toUpperCase(Locale.ROOT).replaceAll("[^A-Z0-9]","");
        p=p.substring(p.length()-12);
        return "RC-"+p.substring(0,4)+"-"+p.substring(4,8)+"-"+p.substring(8);
    }
    Response claim(String code,String phone,String pin) throws Exception {
        return call("POST","/api/v1/member/claim",Map.of("cardCode",code,"phone",phone,"pin",pin),null);
    }
    record SoldMember(String id,String phone,String code,String recoveryCode){}
    SoldMember claimedMember(String root,String planId) throws Exception {
        String phone=nextPhone(),code=stockCard(root);
        var sold=sell(root,UUID.randomUUID(),phone,code,planId);assertEquals(200,sold.status(),sold.json().toString());
        var claimed=claim(code,phone,OK_PIN);assertEquals(200,claimed.status(),claimed.json().toString());
        assertTrue(claimed.json().path("recoveryCode").isNull(),"the member keeps the code printed with the card");
        return new SoldMember(sold.text("memberId"),phone,code,printedRecovery(code));
    }
    Instant instantOf(Response r,String field){return Instant.parse(r.text(field));}

    @Test void memberSignsInWithTheMemberNumberUnderTheSameLockoutAsThePhone() throws Exception {
        String root=superAccess(),planId=plan(root,"ذهبية "+UUID.randomUUID(),6,true),phone=nextPhone(),code=stockCard(root);
        var sold=sell(root,UUID.randomUUID(),phone,code,planId);
        assertEquals(200,sold.status(),sold.json().toString());
        String number=sold.text("memberNumber");
        assertEquals(401,login(number,OK_PIN).status(),"no PIN before the card claim");
        assertEquals(200,claim(code,phone,OK_PIN).status());

        var byNumber=login(number,OK_PIN);
        assertEquals(200,byNumber.status(),byNumber.json().toString());
        assertEquals(sold.text("memberId"),byNumber.json().path("account").path("id").asString());
        assertEquals("MEMBER",byNumber.json().path("account").path("role").asString());
        assertEquals(number,call("GET","/api/v1/member/me",null,byNumber.access()).text("memberNumber"));
        assertEquals(200,login(number.toLowerCase(Locale.ROOT).replace("-"," "),OK_PIN).status(),"typed loosely");

        var unknown=login("JVX-99999999",OK_PIN);
        assertEquals(401,unknown.status());
        var wrong=login(number,"048292");
        assertEquals(401,wrong.status());
        assertEquals(unknown.text("code"),wrong.text("code"),"unknown number and wrong PIN are indistinguishable");
        assertEquals(401,login("not a number",OK_PIN).status());

        // The first wrong PIN above counts: number and phone share one per-account counter.
        Response last=wrong;
        for(int i=0;i<10 && last.status()!=423;i++)last=login(i%2==0?phone:number,"048292");
        assertEquals(423,last.status(),"wrong PINs through either identifier lock the same account");
        assertEquals(423,login(number,OK_PIN).status());
        assertEquals(423,login(phone,OK_PIN).status());
    }

    @Test void soldMemberClaimsPinWithTheCardThenLogsInAndGetsAShortLivedQr() throws Exception {
        String root=superAccess(),planId=plan(root,"بلاتينية "+UUID.randomUUID(),6,true),phone=nextPhone(),code=stockCard(root);
        UUID request=UUID.randomUUID();
        var sold=sell(root,request,phone,code,planId);
        assertEquals(200,sold.status(),sold.json().toString());
        assertTrue(sold.text("memberNumber").matches("JVX-[0-9]{6,}"));
        assertEquals(com.jovx.api.membership.model.MembershipModels.Terms.end(START,6),instantOf(sold,"expiresAt"));
        assertEquals(1900,sold.json().path("payment").path("amount").asLong());
        assertEquals("SYP",sold.json().path("payment").path("currency").asString());
        var replay=sell(root,request,phone,code,planId);
        assertEquals(200,replay.status());assertEquals(sold.text("memberId"),replay.text("memberId"),"a retried sale returns the first result");
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM membership_payments WHERE member_account_id=?",Integer.class,sold.text("memberId")));

        assertEquals(401,login(phone,OK_PIN).status(),"no PIN before the card claim");
        assertEquals("CARD_CLAIM_REJECTED",claim(code,nextPhone(),OK_PIN).text("code"),"phone must match the seller's record");
        assertEquals("CARD_CLAIM_REJECTED",claim("UNKNOWN-CARD-1",phone,OK_PIN).text("code"));
        assertEquals(200,claim(code,phone,OK_PIN).status());
        var again=claim(code,phone,OK_PIN_9);
        assertEquals(409,again.status());assertEquals("ACCOUNT_ALREADY_CLAIMED",again.text("code"));

        var member=login(phone,OK_PIN);
        assertEquals(200,member.status());assertEquals("MEMBER",member.json().path("account").path("role").asString());
        var me=call("GET","/api/v1/member/me",null,member.access());
        assertEquals(200,me.status());assertEquals("ACTIVE",me.text("state"));assertTrue(me.json().path("canShowQr").asBoolean());
        String masked=me.json().path("card").path("maskedCode").asString();
        assertTrue(masked.endsWith(code.substring(code.length()-4)));assertFalse(masked.contains(code),"full card code never leaves the server");
        var token=call("POST","/api/v1/member/scan-token",null,member.access());
        assertEquals(200,token.status());assertTrue(token.text("token").startsWith("JX2."));
        assertEquals(TIME.instant().plusSeconds(60),instantOf(token,"expiresAt"));
        assertEquals(0,jdbc.queryForObject("SELECT COUNT(*) FROM member_scan_tokens WHERE token_digest=?",Integer.class,token.text("token")),"only the digest is stored");
        call("POST","/api/v1/member/scan-token",null,member.access());
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM member_scan_tokens WHERE member_account_id=?",Integer.class,sold.text("memberId")),"a new QR replaces the old one");
        var points=call("GET","/api/v1/member/points",null,member.access());
        assertEquals(0,points.json().path("balance").asLong());assertFalse(points.json().path("frozen").asBoolean());
        assertEquals(0,call("GET","/api/v1/member/points/history",null,member.access()).json().size());
    }

    @Test void renewalAddsToTheRemainingTermOrStartsTodayAndAnExpiredMemberSeesAFrozenState() throws Exception {
        String root=superAccess(),planId=plan(root,"تجديد "+UUID.randomUUID(),6,true);
        var m=claimedMember(root,planId);
        Instant first=com.jovx.api.membership.model.MembershipModels.Terms.end(START,6);
        TIME.advance(Duration.ofDays(10));
        var renewed=call("POST","/api/v1/admin/members/"+m.id()+"/renewals",Map.of("requestId",UUID.randomUUID(),"planId",planId,
            "payment",Map.of("method","TRANSFER")),superAccess());
        assertEquals(200,renewed.status(),renewed.json().toString());
        Instant second=com.jovx.api.membership.model.MembershipModels.Terms.end(first,6);
        assertEquals(second,instantOf(renewed,"expiresAt"),"remaining days are kept");

        TIME.instant=second.plus(Duration.ofDays(3));
        var member=login(m.phone(),OK_PIN);
        assertEquals(200,member.status(),"an expired member still logs in");
        assertEquals("EXPIRED",call("GET","/api/v1/member/me",null,member.access()).text("state"));
        var qr=call("POST","/api/v1/member/scan-token",null,member.access());
        assertEquals(409,qr.status());assertEquals("MEMBERSHIP_EXPIRED",qr.text("code"));
        assertTrue(call("GET","/api/v1/member/points",null,member.access()).json().path("frozen").asBoolean());

        var late=call("POST","/api/v1/admin/members/"+m.id()+"/renewals",Map.of("requestId",UUID.randomUUID(),"planId",planId,
            "payment",Map.of("method","CASH")),superAccess());
        assertEquals(com.jovx.api.membership.model.MembershipModels.Terms.end(TIME.instant(),6),instantOf(late,"expiresAt"),"an expired term restarts today");
        var detail=call("GET","/api/v1/admin/members/"+m.id(),null,superAccess());
        assertEquals(3,detail.json().path("payments").size());assertTrue(detail.json().path("claimed").asBoolean());
    }

    @Test void cardStockRejectsDuplicatesAndAFailedSaleLeavesNothingBehind() throws Exception {
        String root=superAccess(),planId=plan(root,"مخزون "+UUID.randomUUID(),6,true),code=stockCard(root);
        var batch=call("POST","/api/v1/admin/member-cards/batches",Map.of("batchLabel","ثانية","codes",List.of(code," NEW-"+UUID.randomUUID().toString().substring(0,8)+" ","bad code!")),root);
        assertEquals(1,batch.json().path("added").asInt());
        assertEquals(code,batch.json().path("alreadyRegistered").get(0).asString());
        assertEquals("bad code!",batch.json().path("invalid").get(0).asString());

        var taken=claimedMember(root,planId);
        var duplicatePhone=sell(root,UUID.randomUUID(),taken.phone(),code,planId);
        assertEquals(409,duplicatePhone.status());assertEquals("PHONE_ALREADY_REGISTERED",duplicatePhone.text("code"));
        assertEquals("IN_STOCK",jdbc.queryForObject("SELECT status FROM member_cards WHERE code=?",String.class,code),"rolled back");
        var soldCard=sell(root,UUID.randomUUID(),nextPhone(),taken.code(),planId);
        assertEquals(409,soldCard.status());assertEquals("CARD_NOT_AVAILABLE",soldCard.text("code"));
        String inactive=plan(root,"موقوفة "+UUID.randomUUID(),6,false);
        assertEquals("PLAN_INACTIVE",sell(root,UUID.randomUUID(),nextPhone(),code,inactive).text("code"));
        var publicPlans=call("GET","/api/v1/public/membership-plans",null,null);
        assertEquals(200,publicPlans.status());
        assertTrue(publicPlans.json().toString().contains(planId));assertFalse(publicPlans.json().toString().contains(inactive));
    }

    @Test void suspendedCardStopsTheQrButNotTheLoginAndAdministrationResetsThePin() throws Exception {
        String root=superAccess(),planId=plan(root,"إيقاف "+UUID.randomUUID(),6,true);
        var m=claimedMember(root,planId);
        var member=login(m.phone(),OK_PIN);
        assertEquals(200,call("POST","/api/v1/member/scan-token",null,member.access()).status());
        assertEquals(204,call("POST","/api/v1/admin/members/"+m.id()+"/card/suspension",null,root).status());
        assertEquals(409,call("POST","/api/v1/admin/members/"+m.id()+"/card/suspension",null,root).status());
        assertEquals(0,jdbc.queryForObject("SELECT COUNT(*) FROM member_scan_tokens WHERE member_account_id=? AND consumed_at IS NULL",Integer.class,m.id()));
        assertEquals("CARD_NOT_ACTIVE",call("POST","/api/v1/member/scan-token",null,member.access()).text("code"));
        assertEquals("SUSPENDED",call("GET","/api/v1/member/me",null,member.access()).json().path("card").path("status").asString());

        assertEquals(204,call("PUT","/api/v1/admin/members/"+m.id()+"/pin",Map.of("pin",OK_PIN_4),root).status());
        assertEquals(401,call("GET","/api/v1/member/me",null,member.access()).status(),"reset ends every session");
        assertEquals(401,login(m.phone(),OK_PIN).status());
        assertEquals(200,login(m.phone(),OK_PIN_4).status());

        String phone=nextPhone(),code=stockCard(root);
        String unclaimed=sell(root,UUID.randomUUID(),phone,code,planId).text("memberId");
        var refused=call("PUT","/api/v1/admin/members/"+unclaimed+"/pin",Map.of("pin",OK_PIN_4),root);
        assertEquals(409,refused.status());assertEquals("MEMBER_NOT_CLAIMED",refused.text("code"));
        assertEquals(204,call("POST","/api/v1/admin/members/"+unclaimed+"/card/suspension",null,root).status());
        assertEquals("CARD_SUSPENDED",claim(code,phone,OK_PIN).text("code"));
    }

    @Test void staffCorrectTheNameAndPhoneAndBringASuspendedCardBack() throws Exception {
        String root=superAccess(),planId=plan(root,"تعديل "+UUID.randomUUID(),6,true);
        var m=claimedMember(root,planId);var other=claimedMember(root,planId);
        String admin="/api/v1/admin/members/"+m.id(),phone=nextPhone();
        var member=login(m.phone(),OK_PIN);
        assertEquals(204,call("PUT",admin+"/identity",Map.of("name"," اسم مصحح ","phone",phone),root).status());
        var file=call("GET",admin,null,root);
        assertEquals("اسم مصحح",file.text("name"));assertEquals(phone,file.text("phone"));
        assertEquals(200,call("GET","/api/v1/member/me",null,member.access()).status(),"the member stays signed in");
        assertEquals(401,login(m.phone(),OK_PIN).status(),"the old phone no longer signs in");
        member=login(phone,OK_PIN);assertEquals(200,member.status());
        var taken=call("PUT",admin+"/identity",Map.of("name","اسم","phone",other.phone()),root);
        assertEquals(409,taken.status());assertEquals("PHONE_ALREADY_REGISTERED",taken.text("code"));
        assertEquals("اسم مصحح",call("GET",admin,null,root).text("name"),"a refused change leaves nothing behind");
        assertEquals(400,call("PUT",admin+"/identity",Map.of("name"," ","phone",phone),root).status());
        assertEquals(400,call("PUT",admin+"/identity",Map.of("name","اسم","phone","abc"),root).status());
        assertEquals("MEMBER_NOT_FOUND",call("PUT","/api/v1/admin/members/"+UUID.randomUUID()+"/identity",Map.of("name","اسم","phone",nextPhone()),root).text("code"));

        assertEquals("CARD_NOT_SUSPENDED",call("POST",admin+"/card/reactivation",null,root).text("code"));
        assertEquals(204,call("POST",admin+"/card/suspension",null,root).status());
        assertEquals("CARD_NOT_ACTIVE",call("POST","/api/v1/member/scan-token",null,member.access()).text("code"));
        assertEquals(204,call("POST",admin+"/card/reactivation",null,root).status());
        assertEquals(200,call("POST","/api/v1/member/scan-token",null,member.access()).status());
        assertEquals(403,call("PUT",admin+"/identity",Map.of("name","اسم","phone",phone),member.access()).status());
        assertEquals(403,call("POST",admin+"/card/reactivation",null,member.access()).status());
    }

    @Test void aReplacedCardStopsForGoodAndTheMemberKeepsEverythingElse() throws Exception {
        String root=superAccess(),planId=plan(root,"استبدال "+UUID.randomUUID(),6,true);
        var m=claimedMember(root,planId);var other=claimedMember(root,planId);
        String admin="/api/v1/admin/members/"+m.id(),fresh="NEW-"+UUID.randomUUID().toString().substring(0,8).toUpperCase();
        var before=call("GET",admin,null,root);
        var member=login(m.phone(),OK_PIN);

        assertEquals("CARD_NOT_AVAILABLE",call("PUT",admin+"/card",Map.of("cardCode",other.code()),root).text("code"));
        assertEquals("CARD_NOT_AVAILABLE",call("PUT",admin+"/card",Map.of("cardCode",m.code()),root).text("code"));
        assertEquals("INVALID_CARD_CODE",call("PUT",admin+"/card",Map.of("cardCode","bad code!"),root).text("code"));
        assertEquals("INVALID_RECOVERY_CODE",call("PUT",admin+"/card",Map.of("cardCode",fresh,"recoveryCode","xx"),root).text("code"));
        assertEquals(403,call("PUT",admin+"/card",Map.of("cardCode",fresh),member.access()).status());
        assertEquals(m.code(),call("GET",admin,null,root).json().path("card").path("code").asString(),"a refusal changes nothing");

        // A suspended card can be replaced too; the new one is in use at once.
        assertEquals(204,call("POST",admin+"/card/suspension",null,root).status());
        assertEquals(204,call("PUT",admin+"/card",Map.of("cardCode",fresh),root).status());
        var after=call("GET",admin,null,root);
        assertEquals(fresh,after.json().path("card").path("code").asString());
        assertEquals("ASSIGNED",after.json().path("card").path("status").asString());
        assertEquals(before.text("expiresAt"),after.text("expiresAt"));
        assertEquals(before.text("memberNumber"),after.text("memberNumber"));
        assertEquals(200,call("GET","/api/v1/member/me",null,member.access()).status(),"the member stays signed in");
        assertEquals(200,call("POST","/api/v1/member/scan-token",null,member.access()).status());

        // The old card: not usable, not sellable, not brought back.
        assertEquals("SUSPENDED",call("POST","/api/v1/member/card-state",Map.of("cardCode",m.code()),null).text("state"));
        assertEquals("ACTIVATED",call("POST","/api/v1/member/card-state",Map.of("cardCode",fresh),null).text("state"));
        assertEquals("CARD_NOT_AVAILABLE",sell(root,UUID.randomUUID(),nextPhone(),m.code(),planId).text("code"));
        assertEquals("CARD_NOT_SUSPENDED",call("POST",admin+"/card/reactivation",null,root).text("code"));
        assertFalse(listed("filter=CARD_SUSPENDED",root).contains(m.id()),"the old card does not mark the member");
        assertEquals(204,call("POST",admin+"/card/suspension",null,root).status());
        assertEquals(204,call("POST",admin+"/card/reactivation",null,root).status());
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM member_cards WHERE member_account_id=? AND status='ASSIGNED'",Integer.class,m.id()));
        assertEquals("SUSPENDED",jdbc.queryForObject("SELECT status FROM member_cards WHERE code=?",String.class,m.code()));
    }

    @Test void staffDeleteAMemberWithoutARequestOnce() throws Exception {
        String root=superAccess(),planId=plan(root,"حذف "+UUID.randomUUID(),6,true);
        var m=claimedMember(root,planId);var member=login(m.phone(),OK_PIN);
        String route="/api/v1/admin/members/"+m.id()+"/deletion";
        assertEquals(403,call("POST",route,null,member.access()).status());
        var done=call("POST",route,null,root);
        assertEquals(200,done.status());assertEquals("COMPLETED",done.text("status"));assertEquals("ADMIN",done.text("source"));
        assertEquals(401,call("GET","/api/v1/member/me",null,member.access()).status());
        assertEquals(401,login(m.phone(),OK_PIN).status());
        assertEquals("MEMBER_NOT_FOUND",call("POST",route,null,root).text("code"));
        assertEquals(200,sell(root,UUID.randomUUID(),m.phone(),stockCard(root),planId).status(),"the phone is free again");
        assertEquals("CARD_NOT_AVAILABLE",sell(root,UUID.randomUUID(),nextPhone(),m.code(),planId).text("code"));

        // A member who asked for it themself: their own request is completed, no second one is recorded.
        var asked=claimedMember(root,planId);
        assertTrue(call("POST","/api/v1/member/account-deletion",Map.of("currentPin",OK_PIN,"source","APP"),login(asked.phone(),OK_PIN).access()).status()<300);
        assertEquals("APP",call("POST","/api/v1/admin/members/"+asked.id()+"/deletion",null,root).text("source"));
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM account_deletion_requests WHERE member_account_id=?",Integer.class,asked.id()));
    }

    @Test void onlySuperAdminOrAdminWithMemberManageSellsAndSearchesMembers() throws Exception {
        String root=superAccess(),planId=plan(root,"صلاحيات "+UUID.randomUUID(),6,true);
        var m=claimedMember(root,planId);
        var admin=login(account(AccountRole.ADMIN));var owner=partner();var member=login(m.phone(),OK_PIN);
        for(String token:List.of(admin.access(),owner.access(),member.access()))
            assertEquals(403,call("GET","/api/v1/admin/members",null,token).status());
        assertEquals(401,call("GET","/api/v1/admin/members",null,null).status());
        assertEquals(401,call("GET","/api/v1/member/me",null,null).status());
        assertEquals(403,call("GET","/api/v1/member/me",null,root).status());
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("member.manage")).status());
        var found=call("GET","/api/v1/admin/members?q="+m.phone().substring(m.phone().length()-6),null,admin.access());
        assertEquals(200,found.status());assertEquals(m.id(),found.json().get(0).path("id").asString());
        var byNumber=call("GET","/api/v1/admin/members/"+m.id(),null,admin.access()).text("memberNumber");
        assertEquals(m.id(),call("GET","/api/v1/admin/members?q="+byNumber,null,admin.access()).json().get(0).path("id").asString());
        var sold=sell(admin.access(),UUID.randomUUID(),nextPhone(),stockCard(admin.access()),planId);
        assertEquals(200,sold.status());
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM membership_events WHERE member_account_id=? AND action='MEMBERSHIP_SOLD'",
            Integer.class,sold.text("memberId")));
    }

    List<String> listed(String query,String access) throws Exception {
        var ids=new ArrayList<String>();
        for(var row:call("GET","/api/v1/admin/members?"+query,null,access).json()) ids.add(row.path("id").asString());
        return ids;
    }

    @Test void theMemberFilterIsAppliedByTheServerToListAndSearch() throws Exception {
        String root=superAccess(),planId=plan(root,"تصفية "+UUID.randomUUID(),6,true);
        var active=claimedMember(root,planId);var expired=claimedMember(root,planId);var suspended=claimedMember(root,planId);
        jdbc.update("UPDATE members SET starts_at=now()-interval '2 days',expires_at=now()-interval '1 day' WHERE account_id=?",expired.id());
        assertEquals(204,call("POST","/api/v1/admin/members/"+suspended.id()+"/card/suspension",null,root).status());

        assertTrue(listed("filter=EXPIRED",root).contains(expired.id()));
        assertFalse(listed("filter=EXPIRED",root).contains(active.id()));
        assertTrue(listed("filter=ACTIVE",root).contains(active.id()));
        assertFalse(listed("filter=ACTIVE",root).contains(expired.id()));
        assertTrue(listed("filter=CARD_SUSPENDED",root).contains(suspended.id()));
        assertFalse(listed("filter=CARD_SUSPENDED",root).contains(active.id()));
        String phone=expired.phone().substring(expired.phone().length()-6);
        assertEquals(List.of(expired.id()),listed("filter=EXPIRED&q="+phone,root));
        assertEquals(List.of(),listed("filter=ACTIVE&q="+phone,root));
        assertEquals(400,call("GET","/api/v1/admin/members?filter=NOPE",null,root).status());
    }

    // ---- account details (V18) ----
    Response birthDate(String access,Object body) throws Exception {return call("PUT","/api/v1/member/birth-date",body,access);}
    Map<String,Object> born(Object date){return Map.of("birthDate",date);}
    String storedBirthDate(String member){return jdbc.queryForObject("SELECT CAST(birth_date AS text) FROM members WHERE account_id=?",String.class,member);}
    int birthDateEvents(String member,String action){return jdbc.queryForObject(
        "SELECT COUNT(*) FROM membership_events WHERE member_account_id=? AND actor_id=? AND action=?",Integer.class,member,member,action);}

    @Test void memberProfileCarriesTheAccountDetailsAndServerCountedDays() throws Exception {
        String root=superAccess(),planId=plan(root,"تفاصيل "+UUID.randomUUID(),6,true),phone=nextPhone(),code=stockCard(root);
        var sold=sell(root,UUID.randomUUID(),phone,code,planId);assertEquals(200,sold.status(),sold.json().toString());
        String id=sold.text("memberId");
        TIME.advance(Duration.ofHours(1));
        assertEquals(200,claim(code,phone,OK_PIN).status());
        Instant claimed=TIME.instant(),expires=instantOf(sold,"expiresAt");

        var member=login(phone,OK_PIN);
        var me=call("GET","/api/v1/member/me",null,member.access());
        assertEquals(200,me.status(),me.json().toString());
        assertEquals(phone,me.text("phone"));
        assertTrue(me.json().has("birthDate"));assertTrue(me.json().path("birthDate").isNull());
        assertTrue(me.json().has("avatarUrl"));assertTrue(me.json().path("avatarUrl").isNull());
        assertEquals("ACTIVE",me.text("accountStatus"));
        assertEquals(jdbc.queryForObject("SELECT created_at FROM users WHERE id=?",java.sql.Timestamp.class,id).toInstant(),
            instantOf(me,"accountCreatedAt"));
        assertEquals(claimed,instantOf(me,"claimedAt"));
        assertEquals(planId,me.text("planId"));assertEquals(5,me.json().path("familySlots").asInt());
        assertEquals(com.jovx.api.membership.model.MembershipModels.Terms.daysRemaining(claimed,expires),
            me.json().path("daysRemaining").asInt());
        var card=me.json().path("card");
        assertEquals(jdbc.queryForObject("SELECT id FROM member_cards WHERE code=?",String.class,code).strip(),card.path("id").asString());
        assertEquals(START,Instant.parse(card.path("assignedAt").asString()));
        assertEquals("ASSIGNED",card.path("status").asString());
        assertFalse(me.json().toString().contains(code),"full card code never leaves the server");

        for(var expected:Map.of(expires.minus(Duration.ofDays(1)).minusSeconds(1),2,expires.minus(Duration.ofDays(1)),1,
                expires.minusSeconds(1),1,expires,0,expires.plus(Duration.ofDays(2)),0).entrySet()){
            TIME.instant=expected.getKey();
            var later=call("GET","/api/v1/member/me",null,login(phone,OK_PIN).access());
            assertEquals(expected.getValue(),later.json().path("daysRemaining").asInt(),expected.getKey().toString());
            assertEquals(expected.getValue()==0?"EXPIRED":"ACTIVE",later.text("state"));
        }
    }

    @Test void memberSetsChangesAndClearsTheBirthDateAndOnlyRealChangesAreAudited() throws Exception {
        String root=superAccess(),planId=plan(root,"ميلاد "+UUID.randomUUID(),6,true);
        var m=claimedMember(root,planId);var other=claimedMember(root,planId);
        String access=login(m.phone(),OK_PIN).access();

        assertEquals(204,birthDate(access,born("1990-05-17")).status());
        assertEquals("1990-05-17",call("GET","/api/v1/member/me",null,access).text("birthDate"));
        assertEquals("1990-05-17",storedBirthDate(m.id()));
        assertNull(storedBirthDate(other.id()),"only the signed-in member's row changes");
        assertEquals(204,birthDate(access,born("1990-05-17")).status(),"a retry succeeds");
        assertEquals(1,birthDateEvents(m.id(),"BIRTH_DATE_CHANGED"));
        assertEquals(204,birthDate(access,born("1988-02-29")).status());
        assertEquals(2,birthDateEvents(m.id(),"BIRTH_DATE_CHANGED"));

        assertEquals(204,birthDate(access,"{\"birthDate\":null}").status());
        assertTrue(call("GET","/api/v1/member/me",null,access).json().path("birthDate").isNull());
        assertNull(storedBirthDate(m.id()));
        assertEquals(204,birthDate(access,"{\"birthDate\":null}").status());
        assertEquals(1,birthDateEvents(m.id(),"BIRTH_DATE_CLEARED"));
        assertEquals(204,birthDate(access,born("1990-05-17")).status());
        assertEquals(204,birthDate(access,"{}").status(),"an omitted field clears too (the Dart client drops nulls)");
        assertNull(storedBirthDate(m.id()));
    }

    @Test void birthDateOutsideTheAllowedRangeOrMalformedIsRefusedAndKeepsTheStoredValue() throws Exception {
        String root=superAccess(),planId=plan(root,"حدود "+UUID.randomUUID(),6,true);
        var m=claimedMember(root,planId);String access=login(m.phone(),OK_PIN).access();
        LocalDate today=LocalDate.ofInstant(TIME.instant(),com.jovx.api.membership.model.MembershipModels.DAMASCUS);
        assertEquals(204,birthDate(access,born(today.minusYears(120).toString())).status(),"exactly 120 years");
        assertEquals(204,birthDate(access,born(today.minusDays(1).toString())).status(),"yesterday");

        for(LocalDate date:List.of(today,today.plusDays(1),today.minusYears(120).minusDays(1))){
            var refused=birthDate(access,born(date.toString()));
            assertEquals(400,refused.status(),date.toString());assertEquals("BIRTH_DATE_INVALID",refused.text("code"));
            assertEquals(400,refused.json().path("status").asInt());
        }
        for(Object body:List.of(born("17/05/1990"),born("1990-5-7"),born("1990-13-01"),born("2001-02-29"),born(""),
                born("1990-05-17T00:00:00Z"),born(19900517),born(List.of(1990,5,17)),Map.of("birthdate","1990-05-17"),"not json")){
            var refused=birthDate(access,body);
            assertEquals(400,refused.status(),body.toString());assertEquals("INVALID_REQUEST",refused.text("code"),body.toString());
        }
        assertEquals(today.minusDays(1).toString(),storedBirthDate(m.id()));
        assertThrows(org.springframework.dao.DataIntegrityViolationException.class,
            ()->jdbc.update("UPDATE members SET birth_date=DATE '1899-12-31' WHERE account_id=?",m.id()));
    }

    @Test void onlyTheMemberCanWriteABirthDate() throws Exception {
        String root=superAccess(),planId=plan(root,"منع "+UUID.randomUUID(),6,true);
        var m=claimedMember(root,planId);
        var admin=login(account(AccountRole.ADMIN));var owner=partner();
        assertEquals(401,birthDate(null,born("1990-05-17")).status());
        for(String token:List.of(root,admin.access(),owner.access()))
            assertEquals(403,birthDate(token,born("1990-05-17")).status());
        assertNull(storedBirthDate(m.id()));
        String old=login(m.phone(),OK_PIN).access();login(m.phone(),OK_PIN);
        assertEquals(401,birthDate(old,born("1990-05-17")).status(),"a replaced session cannot write");
        assertNull(storedBirthDate(m.id()));
    }

    // ---- member avatar (V19) ----
    Response avatar(String access,byte[] bytes) throws Exception {
        String boundary="jovx"+UUID.randomUUID();
        var out=new java.io.ByteArrayOutputStream();
        out.write(("--"+boundary+"\r\nContent-Disposition: form-data; name=\"file\"; filename=\"a.bin\"\r\nContent-Type: application/octet-stream\r\n\r\n").getBytes());
        out.write(bytes);out.write(("\r\n--"+boundary+"--\r\n").getBytes());
        var request=HttpRequest.newBuilder(URI.create("http://127.0.0.1:"+port+"/api/v1/member/avatar")).timeout(Duration.ofSeconds(20))
            .header("Content-Type","multipart/form-data; boundary="+boundary).PUT(HttpRequest.BodyPublishers.ofByteArray(out.toByteArray()));
        if(access!=null)request.header("Authorization","Bearer "+access);
        var r=client.send(request.build(),HttpResponse.BodyHandlers.ofString());
        return new Response(r.statusCode(),r.body().isBlank()?JSON.nullNode():JSON.readTree(r.body()),r.headers());
    }
    String avatarKey(String member){return jdbc.queryForObject("SELECT avatar_key FROM members WHERE account_id=?",String.class,member);}
    int avatarEvents(String member,String action){return jdbc.queryForObject(
        "SELECT COUNT(*) FROM membership_events WHERE member_account_id=? AND actor_id=? AND action=?",Integer.class,member,member,action);}

    @Test void memberUploadsReplacesAndDeletesTheirPicture() throws Exception {
        String root=superAccess(),planId=plan(root,"صورة "+UUID.randomUUID(),6,true);
        var m=claimedMember(root,planId);var other=claimedMember(root,planId);
        String access=login(m.phone(),OK_PIN).access();

        var first=avatar(access,png(2400,2400));
        assertEquals(200,first.status(),first.json().toString());
        String firstKey=avatarKey(m.id());
        assertTrue(firstKey.startsWith("avatars/"+m.id()+"/"));
        assertEquals("/api/v1/public/images/"+firstKey,first.text("avatarUrl"));
        assertEquals(first.text("avatarUrl"),call("GET","/api/v1/member/me",null,access).text("avatarUrl"));
        var image=javax.imageio.ImageIO.read(IMAGES.resolve(firstKey).toFile());
        assertEquals(1200,image.getWidth(),"re-encoded and resized");
        assertNull(avatarKey(other.id()),"only the signed-in member's row changes");

        assertEquals(200,avatar(access,png(50,50)).status());
        String secondKey=avatarKey(m.id());
        assertNotEquals(firstKey,secondKey);
        assertTrue(Files.exists(IMAGES.resolve(secondKey)));assertFalse(Files.exists(IMAGES.resolve(firstKey)));
        var refused=avatar(access,"not an image".getBytes());
        assertEquals(400,refused.status());assertEquals("IMAGE_TYPE_NOT_ALLOWED",refused.text("code"));
        assertEquals(secondKey,avatarKey(m.id()));assertEquals(2,avatarEvents(m.id(),"AVATAR_CHANGED"));

        for(int i=0;i<2;i++)assertEquals(204,call("DELETE","/api/v1/member/avatar",null,access).status());
        assertNull(avatarKey(m.id()));assertFalse(Files.exists(IMAGES.resolve(secondKey)));
        assertTrue(call("GET","/api/v1/member/me",null,access).json().path("avatarUrl").isNull());
        assertEquals(1,avatarEvents(m.id(),"AVATAR_REMOVED"));
        assertThrows(org.springframework.dao.DataIntegrityViolationException.class,()->jdbc.update(
            "UPDATE members SET avatar_key=? WHERE account_id=?","avatars/"+other.id()+"/"+UUID.randomUUID()+".jpg",m.id()),
            "a row cannot point into another member's folder");
    }

    @Test void pictureUploadsAreLimitedPerDayAndSurviveConcurrency() throws Exception {
        String root=superAccess(),planId=plan(root,"حد الصور "+UUID.randomUUID(),6,true);
        var m=claimedMember(root,planId);String access=login(m.phone(),OK_PIN).access();
        var pool=Executors.newFixedThreadPool(4);
        try {
            var results=new ArrayList<Future<Response>>();
            for(int i=0;i<4;i++)results.add(pool.submit(()->avatar(access,png(40,40))));
            int stored=0;
            for(var f:results){
                var r=f.get();
                if(r.status()==200)stored++;
                else {assertEquals(409,r.status(),r.json().toString());assertEquals("AVATAR_UPLOAD_IN_PROGRESS",r.text("code"));}
            }
            assertTrue(stored>=1);
            while(stored++<4)assertEquals(200,avatar(access,png(40,40)).status());
        } finally {pool.shutdownNow();}
        try(var files=Files.list(IMAGES.resolve("avatars/"+m.id()))){
            assertEquals(List.of(IMAGES.resolve(avatarKey(m.id()))),files.toList(),"only the referenced object remains");
        }
        for(int i=4;i<10;i++)assertEquals(200,avatar(access,png(40,40)).status());
        assertEquals(204,call("DELETE","/api/v1/member/avatar",null,access).status());
        var limited=avatar(access,png(40,40));
        assertEquals(409,limited.status());assertEquals("AVATAR_CHANGE_LIMIT",limited.text("code"));
        assertNull(avatarKey(m.id()));
        TIME.advance(Duration.ofHours(24).plusSeconds(1));
        assertEquals(200,avatar(login(m.phone(),OK_PIN).access(),png(40,40)).status());
    }

    @Test void onlyTheMemberCanChangeAPicture() throws Exception {
        String root=superAccess(),planId=plan(root,"منع الصورة "+UUID.randomUUID(),6,true);
        var m=claimedMember(root,planId);
        var admin=login(account(AccountRole.ADMIN));var owner=partner();
        assertEquals(401,avatar(null,png(40,40)).status());
        for(String token:List.of(root,admin.access(),owner.access())){
            assertEquals(403,avatar(token,png(40,40)).status());
            assertEquals(403,call("DELETE","/api/v1/member/avatar",null,token).status());
        }
        String old=login(m.phone(),OK_PIN).access();login(m.phone(),OK_PIN);
        assertEquals(401,avatar(old,png(40,40)).status(),"a replaced session cannot write");
        assertNull(avatarKey(m.id()));
    }

    @Test void guestsSeeOnlyActivePartnersWithTheirDiscount() throws Exception {
        partner();
        String admin=superAccess(),pendingName="معلّق "+UUID.randomUUID();
        var body=registration(nextPhone());body.put("storeName",pendingName);
        assertEquals(201,call("POST","/api/v1/admin/partners",body,admin).status());
        var directory=call("GET","/api/v1/public/partners",null,null);
        assertEquals(200,directory.status());
        String text=directory.json().toString();
        assertTrue(text.contains("مطعم أحمد"));assertFalse(text.contains(pendingName),"pending partners are hidden");
        assertFalse(text.contains("account"),"no account data in the public list");
        assertEquals(10,directory.json().get(0).path("discountPercent").asInt());
    }

    // ---- review fixes (2026-11-19) ----
    @Test void reusedSaleRequestIdWithDifferentDataIsRejectedAndConcurrentRetriesReplay() throws Exception {
        String root=superAccess(),planId=plan(root,"خطة طلب "+UUID.randomUUID(),6,true),phone=nextPhone(),code=stockCard(root);
        UUID request=UUID.randomUUID();
        var pool=Executors.newFixedThreadPool(3);
        try {
            var tries=new ArrayList<Future<Response>>();
            for(int i=0;i<3;i++)tries.add(pool.submit(()->sell(root,request,phone,code,planId)));
            var ids=new HashSet<String>();
            for(var t:tries){var r=t.get();assertEquals(200,r.status(),"concurrent retries replay instead of failing: "+r.json());ids.add(r.text("memberId"));}
            assertEquals(1,ids.size());
        } finally {pool.shutdownNow();}
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM membership_payments WHERE request_id=?",Integer.class,request.toString()));
        var otherPlan=plan(root,"خطة أخرى "+UUID.randomUUID(),3,true);
        var reused=sell(root,request,phone,code,otherPlan);
        assertEquals(409,reused.status());assertEquals("REQUEST_ID_REUSED",reused.text("code"));
        assertEquals("REQUEST_ID_REUSED",sell(root,request,nextPhone(),code,planId).text("code"));
        assertEquals("REQUEST_ID_REUSED",sell(root,request,phone,code,planId,"RC-WXYZ-2345-6789").text("code"),"another recovery code");
        for(String bad:List.of("12345","RC-ABCD-EFGH","كود")){
            var refused=sell(root,UUID.randomUUID(),nextPhone(),stockCard(root),planId,bad);
            assertEquals(400,refused.status());assertEquals("INVALID_RECOVERY_CODE",refused.text("code"));
        }
        var without=sell(root,UUID.randomUUID(),nextPhone(),stockCard(root),planId,null);
        assertEquals(200,without.status(),without.json().toString());
        assertEquals(0,jdbc.queryForObject("SELECT COUNT(*) FROM identity_recovery_codes WHERE account_id=?",Integer.class,without.text("memberId")),"none typed, none stored");
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM identity_recovery_codes WHERE account_id=(SELECT member_account_id FROM membership_payments WHERE request_id=?)",Integer.class,request.toString()),"stored once at the sale");
        String member=jdbc.queryForObject("SELECT member_account_id FROM membership_payments WHERE request_id=?",String.class,request.toString()).strip();
        UUID renewal=UUID.randomUUID();
        var body=Map.of("requestId",renewal,"planId",planId,"payment",Map.of("method","CASH"));
        assertEquals(200,call("POST","/api/v1/admin/members/"+member+"/renewals",body,root).status());
        assertEquals(200,call("POST","/api/v1/admin/members/"+member+"/renewals",body,root).status());
        var changed=call("POST","/api/v1/admin/members/"+member+"/renewals",Map.of("requestId",renewal,"planId",otherPlan,"payment",Map.of("method","CASH")),root);
        assertEquals("REQUEST_ID_REUSED",changed.text("code"));
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM membership_payments WHERE request_id=?",Integer.class,renewal.toString()));
    }
    @Test void partnerListFiltersByStatusAlongsideSearch() throws Exception {
        String root=superAccess(),tag="حالة"+UUID.randomUUID().toString().substring(0,8);
        var ids=new ArrayList<String>();
        for(int i=0;i<2;i++){
            var body=registration(nextPhone());body.put("storeName",tag+" متجر "+i);
            var created=call("POST","/api/v1/admin/partners",body,root);
            assertEquals(201,created.status());ids.add(created.text("partnerId"));
            if(i==0)activate(root,created);
        }
        String q="?q="+java.net.URLEncoder.encode(tag,java.nio.charset.StandardCharsets.UTF_8);
        var pending=call("GET","/api/v1/admin/partners"+q+"&status=PENDING",null,root);
        assertEquals(200,pending.status());assertEquals(1,pending.json().size());
        assertEquals(ids.get(1),pending.json().get(0).path("partnerId").asString());
        assertEquals("PENDING",pending.json().get(0).path("status").asString());
        var active=call("GET","/api/v1/admin/partners"+q+"&status=ACTIVE",null,root);
        assertEquals(1,active.json().size());assertEquals(ids.get(0),active.json().get(0).path("partnerId").asString());
        assertEquals(2,call("GET","/api/v1/admin/partners"+q,null,root).json().size());
        assertEquals(0,call("GET","/api/v1/admin/partners"+q+"&status=TERMINATED",null,root).json().size());
        assertTrue(pending.json().size()>0&&call("GET","/api/v1/admin/partners?status=PENDING",null,root).json().size()>0,"status alone, no search text");
        assertEquals(400,call("GET","/api/v1/admin/partners?status=BOGUS",null,root).status());
    }
    @Test void partnerListIsPagedAndSearchedOnTheServer() throws Exception {
        String root=superAccess(),tag="بحث"+UUID.randomUUID().toString().substring(0,8);
        var phones=new ArrayList<String>();
        for(int i=0;i<3;i++){
            String phone=nextPhone();phones.add(phone);var body=registration(phone);body.put("storeName",tag+" متجر "+i);
            assertEquals(201,call("POST","/api/v1/admin/partners",body,root).status());
        }
        var byStore=call("GET","/api/v1/admin/partners?q="+java.net.URLEncoder.encode(tag,java.nio.charset.StandardCharsets.UTF_8),null,root);
        assertEquals(200,byStore.status());assertEquals(3,byStore.json().size());
        var first=call("GET","/api/v1/admin/partners?q="+java.net.URLEncoder.encode(tag,java.nio.charset.StandardCharsets.UTF_8)+"&limit=2",null,root);
        var second=call("GET","/api/v1/admin/partners?q="+java.net.URLEncoder.encode(tag,java.nio.charset.StandardCharsets.UTF_8)+"&limit=2&offset=2",null,root);
        assertEquals(2,first.json().size());assertEquals(1,second.json().size());
        assertFalse(first.json().toString().contains(second.json().get(0).path("partnerId").asString()));
        String digits=phones.get(1).substring(1);
        var byPhone=call("GET","/api/v1/admin/partners?q=00"+digits,null,root);
        assertEquals(1,byPhone.json().size(),"00-prefixed international number finds the owner");
        assertEquals(1,byPhone.json().get(0).path("storeCount").asInt());
        assertEquals(400,call("GET","/api/v1/admin/partners?limit=101",null,root).status());
        assertEquals(0,call("GET","/api/v1/admin/partners?q=%25%25%25"+UUID.randomUUID(),null,root).json().size(),"LIKE wildcards are literal");
    }
    @Test void unknownApiRoutesNeedLoginAndPublicRoutesStayOpen() throws Exception {
        assertEquals(401,call("GET","/api/v1/does-not-exist",null,null).status());
        assertEquals(200,call("GET","/api/v1/public/partners",null,null).status());
        assertEquals(200,call("GET","/api/v1/public/membership-plans",null,null).status());
        assertEquals(401,call("GET","/api/v1/admin/partners",null,null).status());
        assertEquals(403,call("GET","/api/v1/admin/partners",null,login(account(AccountRole.ADMIN)).access()).status());
        assertEquals(401,call("GET","/not-api",null,null).status());
    }

    // ---- partner wallet (plan decisions 18-23, 36, 58-61) ----
    Response walletPost(String path,String access,long amount,UUID request,String method) throws Exception {
        return call("POST",path,Map.of("requestId",request,"amount",amount,"method",method,"reference","REF-1"),access);
    }
    long walletBalance(String partnerId){
        var rows=jdbc.queryForList("SELECT balance FROM partner_wallets WHERE partner_id=?",Long.class,partnerId);
        return rows.isEmpty()?0:rows.getFirst();
    }
    @Test void topupRequestIsApprovedOnceWithinLimitsAndCreditsTheWallet() throws Exception {
        String root=superAccess();var owner=partner();String partnerId=owner.created().text("partnerId");
        assertEquals(200,call("PUT","/api/v1/admin/wallets/settings",Map.of("minTopup",1000,"maxTopup",100000,"lowBalanceThreshold",200),root).status());
        var low=walletPost("/api/v1/partner/wallet/topups",owner.access(),500,UUID.randomUUID(),"CASH");
        assertEquals(400,low.status());assertEquals("TOPUP_OUT_OF_LIMITS",low.text("code"));
        UUID request=UUID.randomUUID();
        var created=walletPost("/api/v1/partner/wallet/topups",owner.access(),50000,request,"SHAM_CASH");
        assertEquals(201,created.status(),created.json().toString());assertEquals("PENDING",created.text("status"));
        assertEquals(created.text("id"),walletPost("/api/v1/partner/wallet/topups",owner.access(),50000,request,"SHAM_CASH").text("id"),"retry returns the first request");
        assertEquals(0,walletBalance(partnerId),"nothing is credited before approval");
        var wallet=call("GET","/api/v1/partner/wallet",null,owner.access());
        assertTrue(wallet.json().path("low").asBoolean());assertTrue(wallet.json().path("canRequestRefund").asBoolean());
        String id=created.text("id");
        assertEquals("APPROVED",call("POST","/api/v1/admin/wallets/requests/"+id+"/approve",null,root).text("status"));
        var again=call("POST","/api/v1/admin/wallets/requests/"+id+"/approve",null,root);
        assertEquals(409,again.status());assertEquals("WALLET_REQUEST_DECIDED",again.text("code"));
        assertEquals(50000,walletBalance(partnerId));
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM wallet_ledger WHERE partner_id=? AND kind='TOPUP_APPROVED' AND delta=50000",Integer.class,partnerId));
        assertFalse(call("GET","/api/v1/partner/wallet",null,owner.access()).json().path("low").asBoolean());
    }
    @Test void refundHoldsPointsAtOnceAndRejectionReleasesThem() throws Exception {
        String root=superAccess();var owner=partner();String partnerId=owner.created().text("partnerId");
        assertEquals(201,walletPost("/api/v1/admin/wallets/"+partnerId+"/topups",root,10000,UUID.randomUUID(),"CASH").status());
        assertEquals(10000,walletBalance(partnerId));
        var tooMuch=walletPost("/api/v1/partner/wallet/refunds",owner.access(),10001,UUID.randomUUID(),"TRANSFER");
        assertEquals(409,tooMuch.status());assertEquals("INSUFFICIENT_BALANCE",tooMuch.text("code"));
        var refund=walletPost("/api/v1/partner/wallet/refunds",owner.access(),4000,UUID.randomUUID(),"TRANSFER");
        assertEquals(201,refund.status());
        assertEquals(6000,walletBalance(partnerId));
        assertEquals(4000,jdbc.queryForObject("SELECT held FROM partner_wallets WHERE partner_id=?",Long.class,partnerId));
        var noReason=call("POST","/api/v1/admin/wallets/requests/"+refund.text("id")+"/reject",Map.of("reason"," "),root);
        assertEquals(400,noReason.status());
        assertEquals("REJECTED",call("POST","/api/v1/admin/wallets/requests/"+refund.text("id")+"/reject",Map.of("reason","حساب غير صحيح"),root).text("status"));
        assertEquals(10000,walletBalance(partnerId),"rejection returns the held points");
        assertEquals(0,jdbc.queryForObject("SELECT held FROM partner_wallets WHERE partner_id=?",Long.class,partnerId));

        var second=walletPost("/api/v1/partner/wallet/refunds",owner.access(),3000,UUID.randomUUID(),"CASH");
        var noPayout=call("POST","/api/v1/admin/wallets/requests/"+second.text("id")+"/approve",null,root);
        assertEquals(400,noPayout.status());assertEquals("PAYOUT_METHOD_REQUIRED",noPayout.text("code"));
        var paid=call("POST","/api/v1/admin/wallets/requests/"+second.text("id")+"/approve",Map.of("payoutMethod","CASH","payoutReference","سند 4"),root);
        assertEquals("APPROVED",paid.text("status"));assertEquals("CASH",paid.text("payoutMethod"));
        assertEquals(7000,walletBalance(partnerId));
        assertEquals(0,jdbc.queryForObject("SELECT held FROM partner_wallets WHERE partner_id=?",Long.class,partnerId),"paid out: held points leave the wallet");
    }
    @Test void concurrentRefundsNeverOverdrawTheWallet() throws Exception {
        String root=superAccess();var owner=partner();String partnerId=owner.created().text("partnerId");
        walletPost("/api/v1/admin/wallets/"+partnerId+"/topups",root,5000,UUID.randomUUID(),"CASH");
        var pool=Executors.newFixedThreadPool(4);
        try {
            var tasks=new ArrayList<Callable<Integer>>();
            for(int i=0;i<4;i++)tasks.add(()->walletPost("/api/v1/partner/wallet/refunds",owner.access(),2000,UUID.randomUUID(),"CASH").status());
            var codes=new ArrayList<Integer>();for(var f:pool.invokeAll(tasks))codes.add(f.get());
            assertEquals(2,codes.stream().filter(c->c==201).count(),codes.toString());
            assertEquals(2,codes.stream().filter(c->c==409).count(),codes.toString());
        } finally {pool.shutdownNow();}
        assertEquals(1000,walletBalance(partnerId));
        assertEquals(4000,jdbc.queryForObject("SELECT held FROM partner_wallets WHERE partner_id=?",Long.class,partnerId));
    }
    @Test void workspaceGivesTheOwnerEveryStoreAndAnEmployeeOnlyItsStoresAndGrants() throws Exception {
        String root=superAccess();var owner=partner();String phone=nextPhone();
        assertEquals(201,employee(owner,phone,Set.of("catalog.read","wallet.read")).status());
        var mine=call("GET","/api/v1/partner/workspace",null,owner.access());
        assertEquals(200,mine.status());assertTrue(mine.json().path("owner").asBoolean());
        assertEquals(owner.created().text("partnerId"),mine.text("partnerId"));
        assertEquals(owner.created().text("storeId"),mine.json().path("stores").get(0).path("id").asString());
        assertEquals(0,mine.json().path("permissions").size());
        var staff=login(phone,EMPLOYEE_PIN);
        var theirs=call("GET","/api/v1/partner/workspace",null,staff.access());
        assertEquals(200,theirs.status());assertFalse(theirs.json().path("owner").asBoolean());
        assertEquals(1,theirs.json().path("stores").size());
        assertEquals(List.of("catalog.read","wallet.read"),
            java.util.stream.StreamSupport.stream(theirs.json().path("permissions").spliterator(),false).map(n->n.asString()).toList());
        assertEquals(403,call("GET","/api/v1/partner/workspace",null,root).status());
        assertEquals(401,call("GET","/api/v1/partner/workspace",null,null).status());
    }
    @Test void walletAccessFollowsOwnershipGrantsAndPartnerStatus() throws Exception {
        String root=superAccess();var owner=partner();var other=partner();String partnerId=owner.created().text("partnerId");
        var admin=login(account(AccountRole.ADMIN));
        assertEquals(403,call("GET","/api/v1/admin/wallets",null,admin.access()).status());
        assertEquals(403,call("GET","/api/v1/admin/wallets",null,owner.access()).status());
        assertEquals(401,call("GET","/api/v1/partner/wallet",null,null).status());
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("wallet.manage")).status());
        assertEquals(200,call("GET","/api/v1/admin/wallets",null,admin.access()).status());

        String viewer=nextPhone(),payer=nextPhone();
        assertEquals(201,employee(owner,viewer,Set.of("wallet.read")).status());
        assertEquals(201,employee(owner,payer,Set.of("wallet.read","wallet.topup.request")).status());
        var v=login(viewer,EMPLOYEE_PIN);var p=login(payer,EMPLOYEE_PIN);
        var seen=call("GET","/api/v1/partner/wallet",null,v.access());
        assertEquals(200,seen.status());assertEquals(partnerId,seen.text("partnerId"));
        assertFalse(seen.json().path("canRequestTopup").asBoolean());assertFalse(seen.json().path("canRequestRefund").asBoolean());
        assertEquals(403,walletPost("/api/v1/partner/wallet/topups",v.access(),5000,UUID.randomUUID(),"CASH").status());
        assertEquals(201,walletPost("/api/v1/partner/wallet/topups",p.access(),5000,UUID.randomUUID(),"CASH").status());
        assertEquals(403,walletPost("/api/v1/partner/wallet/refunds",p.access(),1,UUID.randomUUID(),"CASH").status(),"refunds are owner-only");
        assertEquals(other.created().text("partnerId"),call("GET","/api/v1/partner/wallet",null,other.access()).text("partnerId"));

        jdbc.update("UPDATE partner_owners SET status='SUSPENDED' WHERE id=?",partnerId);
        var frozen=call("GET","/api/v1/admin/wallets/"+partnerId,null,root);
        assertTrue(frozen.json().path("frozen").asBoolean());
        var direct=walletPost("/api/v1/admin/wallets/"+partnerId+"/topups",root,5000,UUID.randomUUID(),"CASH");
        assertEquals(409,direct.status());assertEquals("PARTNER_NOT_ACTIVE",direct.text("code"));
        String pending=jdbc.queryForObject("SELECT id FROM wallet_requests WHERE partner_id=? AND status='PENDING'",String.class,partnerId).strip();
        assertEquals("PARTNER_NOT_ACTIVE",call("POST","/api/v1/admin/wallets/requests/"+pending+"/approve",null,root).text("code"));
        jdbc.update("UPDATE partner_owners SET status='ACTIVE' WHERE id=?",partnerId);
    }

    // ---- Default city/neighborhood (user decision 2026-11-19) ----
    Response putDefaults(String access,Object city,Object address) throws Exception {
        var body=new LinkedHashMap<String,Object>();body.put("cityId",city);body.put("addressId",address);
        return call("PUT","/api/v1/admin/reference-defaults",body,access);
    }
    @Test void defaultLocationIsSetByAdministrationAndOfferedToFormsAndGuests() throws Exception {
        jdbc.update("DELETE FROM reference_defaults");
        String root=superAccess();var admin=login(account(AccountRole.ADMIN));var owner=partner();
        assertEquals(204,call("GET","/api/v1/public/location-defaults",null,null).status());
        assertTrue(call("GET","/api/v1/reference-data",null,root).json().path("defaults").isNull());
        assertEquals(401,putDefaults(null,CITY,ADDRESS).status());
        assertEquals(403,putDefaults(admin.access(),CITY,ADDRESS).status());
        assertEquals(403,putDefaults(owner.access(),CITY,ADDRESS).status());
        var set=putDefaults(root,CITY,ADDRESS);
        assertEquals(200,set.status());assertEquals(CITY.toString(),set.text("cityId"));assertEquals("حي اختبار",set.text("addressName"));
        var guest=call("GET","/api/v1/public/location-defaults",null,null);
        assertEquals(200,guest.status());assertEquals(ADDRESS.toString(),guest.text("addressId"));assertEquals("مدينة اختبار",guest.text("cityName"));
        assertFalse(guest.json().toString().contains("updated"));
        var forms=call("GET","/api/v1/reference-data",null,owner.access()).json().path("defaults");
        assertEquals(CITY.toString(),forms.path("cityId").asString());assertEquals(ADDRESS.toString(),forms.path("addressId").asString());
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("partner.create")).status());
        String other=UUID.randomUUID().toString();
        jdbc.update("INSERT INTO addresses(id,city_id,name) VALUES (?,?,?)",other,OTHER_CITY.toString(),"حي آخر "+other);
        var changed=putDefaults(admin.access(),OTHER_CITY,other);
        assertEquals(200,changed.status());assertEquals(OTHER_CITY.toString(),changed.text("cityId"));
        assertEquals(other,call("GET","/api/v1/public/location-defaults",null,null).text("addressId"));
    }
    @Test void defaultNeighborhoodMustBelongToTheDefaultCity() throws Exception {
        String root=superAccess();
        assertEquals(204,roleGrants(root,"ADMIN",Set.of()).status());
        var before=jdbc.queryForList("SELECT city_id,address_id FROM reference_defaults");
        var mismatch=putDefaults(root,OTHER_CITY,ADDRESS);
        assertEquals(400,mismatch.status());assertEquals("INVALID_LOCATION_OR_CATEGORY",mismatch.text("code"));
        assertEquals(400,putDefaults(root,UUID.randomUUID(),UUID.randomUUID()).status());
        assertEquals(400,putDefaults(root,CITY,null).status());
        assertEquals(before,jdbc.queryForList("SELECT city_id,address_id FROM reference_defaults"));
    }
    @Test void publicDirectoryFiltersByStoreCityAndHidesSuspendedStores() throws Exception {
        String root=superAccess();var here=partner();var there=partner();
        String other=UUID.randomUUID().toString();
        jdbc.update("INSERT INTO addresses(id,city_id,name) VALUES (?,?,?)",other,OTHER_CITY.toString(),"حي بعيد "+other);
        var body=storeBody("متجر المدينة الثانية");body.put("cityId",OTHER_CITY);body.put("addressId",other);
        var far=call("POST",partnerPath(there)+"/stores",body,root);assertEquals(201,far.status());
        String hereStore=here.created().text("storeId"),farStore=far.text("storeId");
        var inCity=call("GET","/api/v1/public/partners?cityId="+CITY,null,null).json().toString();
        assertTrue(inCity.contains(hereStore));assertFalse(inCity.contains(farStore));
        var inOther=call("GET","/api/v1/public/partners?cityId="+OTHER_CITY,null,null).json().toString();
        assertTrue(inOther.contains(farStore));assertFalse(inOther.contains(hereStore));
        var all=call("GET","/api/v1/public/partners",null,null).json().toString();
        assertTrue(all.contains(hereStore));assertTrue(all.contains(farStore));
        assertFalse(all.contains(here.created().text("partnerId")),"owner ids are not exposed");
        assertEquals(204,call("PUT",partnerPath(there)+"/stores/"+farStore+"/status",Map.of("status","SUSPENDED"),root).status());
        assertFalse(call("GET","/api/v1/public/partners?cityId="+OTHER_CITY,null,null).json().toString().contains(farStore));
    }

    // ---- store catalog (plan decisions 11, 12, 14, 24-28, 62-68) ----
    Map<String,Object> productBody(long price,Long memberPrice,long points,boolean tracked,Integer stock){
        var p=new LinkedHashMap<String,Object>();
        p.put("categoryId","7f0b1c1e-0001-4a00-8000-000000000001");p.put("name","برغر");p.put("description","لحم مشوي");
        p.put("priceAmount",price);p.put("memberPriceAmount",memberPrice);p.put("points",points);p.put("stockTracked",tracked);p.put("stock",stock);
        return p;
    }
    Response createProduct(Partner owner,UUID request,Map<String,Object> product) throws Exception {
        return call("POST","/api/v1/partner/stores/"+owner.created().text("storeId")+"/products",Map.of("requestId",request,"product",product),owner.access());
    }
    Response publicProducts(Partner owner) throws Exception {
        return call("GET","/api/v1/public/stores/"+owner.created().text("storeId")+"/products",null,null);
    }
    Response upload(String access,String productId,byte[] bytes) throws Exception {
        String boundary="jovx"+UUID.randomUUID();
        var out=new java.io.ByteArrayOutputStream();
        out.write(("--"+boundary+"\r\nContent-Disposition: form-data; name=\"file\"; filename=\"p.bin\"\r\nContent-Type: application/octet-stream\r\n\r\n").getBytes());
        out.write(bytes);out.write(("\r\n--"+boundary+"--\r\n").getBytes());
        var request=HttpRequest.newBuilder(URI.create("http://127.0.0.1:"+port+"/api/v1/partner/products/"+productId+"/images"))
            .timeout(Duration.ofSeconds(20)).header("Authorization","Bearer "+access).header("Content-Type","multipart/form-data; boundary="+boundary)
            .POST(HttpRequest.BodyPublishers.ofByteArray(out.toByteArray())).build();
        var r=client.send(request,HttpResponse.BodyHandlers.ofString());
        return new Response(r.statusCode(),r.body().isBlank()?JSON.nullNode():JSON.readTree(r.body()),r.headers());
    }
    static byte[] png(int w,int h) throws Exception {
        var image=new java.awt.image.BufferedImage(w,h,java.awt.image.BufferedImage.TYPE_INT_ARGB);
        var out=new java.io.ByteArrayOutputStream();javax.imageio.ImageIO.write(image,"png",out);return out.toByteArray();
    }
    @Test void productIsReviewedBeforeMembersSeeItAtTheMemberPrice() throws Exception {
        String root=superAccess();var owner=partner();
        var lowPoints=createProduct(owner,UUID.randomUUID(),productBody(10000,null,199,false,null));
        assertEquals(400,lowPoints.status());assertEquals("POINTS_BELOW_MINIMUM",lowPoints.text("code"));
        var weakDiscount=createProduct(owner,UUID.randomUUID(),productBody(10000,9500L,200,false,null));
        assertEquals("MEMBER_PRICE_BELOW_MINIMUM_DISCOUNT",weakDiscount.text("code"),"10% minimum: 9,500 gives only 5%");
        UUID request=UUID.randomUUID();
        var created=createProduct(owner,request,productBody(10000,null,200,true,5));
        assertEquals(201,created.status(),created.json().toString());
        assertEquals("PENDING",created.text("reviewStatus"));assertEquals(9000,created.json().path("memberPriceAmount").asLong());
        assertEquals(200,created.json().path("minimumPoints").asLong());
        assertEquals(created.text("id"),createProduct(owner,request,productBody(10000,null,200,true,5)).text("id"),"retry returns the first product");
        assertEquals(0,publicProducts(owner).json().size(),"pending products are hidden");
        String id=created.text("id");
        assertEquals("APPROVED",call("POST","/api/v1/admin/catalog/products/"+id+"/approve",null,root).text("reviewStatus"));
        var shown=publicProducts(owner).json();
        assertEquals(1,shown.size());assertEquals(9000,shown.get(0).path("memberPriceAmount").asLong());
        assertFalse(shown.get(0).path("outOfStock").asBoolean());

        var stocked=call("PUT","/api/v1/partner/products/"+id+"/stock",Map.of("stock",0),owner.access());
        assertEquals("APPROVED",stocked.text("reviewStatus"),"stock alone keeps the approval");
        assertEquals(0,publicProducts(owner).json().size(),"owner decision 2026-12-21: a sold out product is never shown to customers");
        var own=call("GET","/api/v1/partner/stores/"+owner.created().text("storeId")+"/products",null,owner.access()).json();
        assertEquals(1,own.size(),"the partner's own list keeps it");assertEquals(0,own.get(0).path("stock").asInt());
        assertFalse(own.get(0).path("visibleToMembers").asBoolean(),"and says members do not see it");
        var hidden=call("PUT","/api/v1/partner/products/"+id+"/published",Map.of("published",false),owner.access());
        assertEquals("APPROVED",hidden.text("reviewStatus"));assertEquals(0,publicProducts(owner).json().size());
        call("PUT","/api/v1/partner/products/"+id+"/published",Map.of("published",true),owner.access());

        int version=call("GET","/api/v1/partner/stores/"+owner.created().text("storeId")+"/products",null,owner.access()).json().get(0).path("version").asInt();
        var stale=call("PUT","/api/v1/partner/products/"+id,Map.of("expectedVersion",version-1,"product",productBody(12000,8000L,240,true,0)),owner.access());
        assertEquals(409,stale.status());assertEquals("PRODUCT_CHANGED_RELOAD",stale.text("code"));
        var edited=call("PUT","/api/v1/partner/products/"+id,Map.of("expectedVersion",version,"product",productBody(12000,8000L,240,true,0)),owner.access());
        assertEquals("PENDING",edited.text("reviewStatus"),"a price change returns to review");assertTrue(edited.json().path("customMemberPrice").asBoolean());
        assertEquals(0,publicProducts(owner).json().size());
        assertEquals(204,call("DELETE","/api/v1/partner/products/"+id,null,owner.access()).status());
        assertEquals(0,call("GET","/api/v1/partner/stores/"+owner.created().text("storeId")+"/products",null,owner.access()).json().size());
    }
    @Test void aProductWithoutPointsGetsTheMinimumForItsPriceAndTypedPointsAreKeptOrRefused() throws Exception {
        var owner=partner();
        var omitted=productBody(12345,null,0,false,null);omitted.remove("points");
        var created=createProduct(owner,UUID.randomUUID(),omitted);
        assertEquals(201,created.status(),created.json().toString());String id=created.text("id");
        assertEquals(247,created.json().path("points").asLong(),"no points sent: 2% of 12,345 rounded half up");
        assertEquals(247,created.json().path("minimumPoints").asLong());
        assertEquals(247,jdbc.queryForObject("SELECT points FROM products WHERE id=?",Long.class,id),"the minimum is what is stored");

        var asNull=productBody(20000,null,0,false,null);asNull.put("points",null);
        var edited=call("PUT","/api/v1/partner/products/"+id,Map.of("expectedVersion",created.json().path("version").asInt(),"product",asNull),owner.access());
        assertEquals(200,edited.status(),edited.json().toString());
        assertEquals(400,edited.json().path("points").asLong(),"null points: the minimum for the new price");
        assertEquals(400,jdbc.queryForObject("SELECT points FROM products WHERE id=?",Long.class,id));

        var low=call("PUT","/api/v1/partner/products/"+id,Map.of("expectedVersion",edited.json().path("version").asInt(),"product",productBody(20000,null,399,false,null)),owner.access());
        assertEquals(400,low.status());assertEquals("POINTS_BELOW_MINIMUM",low.text("code"));
        assertEquals(400,jdbc.queryForObject("SELECT points FROM products WHERE id=?",Long.class,id),"a refused edit changes nothing");
        var higher=call("PUT","/api/v1/partner/products/"+id,Map.of("expectedVersion",edited.json().path("version").asInt(),"product",productBody(20000,null,900,false,null)),owner.access());
        assertEquals(200,higher.status(),higher.json().toString());assertEquals(900,higher.json().path("points").asLong(),"typed points above the minimum are kept");
        assertEquals(900,jdbc.queryForObject("SELECT points FROM products WHERE id=?",Long.class,id));
        var negative=productBody(20000,null,-1,false,null);
        assertEquals(400,createProduct(owner,UUID.randomUUID(),negative).status(),"points, when sent, are still validated");
    }
    String named(String root,Partner owner,String name,long price,long points,Integer stock,boolean approve) throws Exception {
        var body=productBody(price,null,points,stock!=null,stock);body.put("name",name);
        var created=createProduct(owner,UUID.randomUUID(),body);assertEquals(201,created.status(),created.json().toString());
        if(approve)assertEquals("APPROVED",call("POST","/api/v1/admin/catalog/products/"+created.text("id")+"/approve",null,root).text("reviewStatus"));
        return created.text("id");
    }
    List<String> names(Response page){
        var out=new ArrayList<String>();for(var n:page.json().path("items"))out.add(n.path("name").asString());return out;
    }
    @Test void publicSearchFiltersSortsAndPagesOnlyVisibleProductsWithArabicInsensitiveText() throws Exception {
        String root=superAccess();var owner=partner();String store=owner.created().text("storeId");
        named(root,owner,"كنافة نابلسية",30000,600,null,true);
        named(root,owner,"إفطار برغر",10000,900,null,true);
        named(root,owner,"عصير برتقال",5000,100,0,true);
        named(root,owner,"منتج معلّق",1000,20,null,false);
        String base="/api/v1/public/products?storeId="+store;

        var all=call("GET",base+"&sort=PRICE_ASC",null,null);
        assertEquals(200,all.status(),all.json().toString());
        assertEquals(2,all.json().path("total").asLong(),"pending and sold-out products stay hidden");
        assertEquals(List.of("إفطار برغر","كنافة نابلسية"),names(all));
        var first=all.json().path("items").get(0);
        assertEquals(9000,first.path("memberPriceAmount").asLong(),"10% automatic member price");
        assertEquals(store,first.path("storeId").asString());assertFalse(first.path("cityName").asString().isBlank());
        assertEquals(List.of("كنافة نابلسية","إفطار برغر"),names(call("GET",base+"&sort=PRICE_DESC",null,null)));
        assertEquals(List.of("إفطار برغر","كنافة نابلسية"),names(call("GET",base+"&sort=POINTS_DESC",null,null)));
        assertEquals("كنافة نابلسية",names(call("GET",base+"&sort=SAVING_DESC",null,null)).getFirst(),"3,000 saved");

        assertEquals(List.of("إفطار برغر"),names(call("GET",base+"&q="+enc("افطار"),null,null)),"hamza-insensitive");
        assertEquals(List.of("كنافة نابلسية"),names(call("GET",base+"&q="+enc("كُنافه"),null,null)),"tashkeel and ta marbuta");
        assertEquals(List.of("إفطار برغر","كنافة نابلسية"),names(call("GET",base+"&inStock=true&sort=PRICE_ASC",null,null)));
        assertEquals(List.of("إفطار برغر"),names(call("GET",base+"&minPrice=5000&maxPrice=20000",null,null)));
        assertEquals(0,call("GET",base+"&categoryId=7f0b1c1e-0002-4a00-8000-000000000002",null,null).json().path("total").asLong());
        String storeName=call("GET","/api/v1/partner/workspace",null,owner.access()).json().path("stores").get(0).path("name").asString();
        assertEquals(2,call("GET",base+"&q="+enc(storeName),null,null).json().path("total").asLong(),"the store name matches its products");

        var page=call("GET",base+"&sort=PRICE_ASC&limit=1&offset=1",null,null);
        assertEquals(2,page.json().path("total").asLong());assertEquals(List.of("كنافة نابلسية"),names(page));
        for(String bad:List.of("&sort=CHEAPEST","&limit=51","&limit=0","&offset=-1","&minPrice=10&maxPrice=5","&minPrice=-1")){
            var refused=call("GET",base+bad,null,null);
            assertEquals(400,refused.status(),bad);assertEquals("INVALID_QUERY",refused.text("code"),bad);
        }
        assertEquals(204,call("PUT","/api/v1/partner/stores/"+store+"/status",Map.of("status","SUSPENDED"),owner.access()).status());
        assertEquals(0,call("GET",base,null,null).json().path("total").asLong(),"a suspended store disappears");
    }
    Map<String,Boolean> favouriteFlags(Response page){
        var out=new LinkedHashMap<String,Boolean>();
        for(var n:page.json().path("items")){assertTrue(n.path("favourite").isBoolean(),"the member list always tells");out.put(n.path("name").asString(),n.path("favourite").asBoolean());}
        return out;
    }
    @Test void membersAndFamilyAccountsMarkProductFavouritesAndTheStoreListNarrowsToTheirOwn() throws Exception {
        String root=superAccess();var owner=partner();String store=owner.created().text("storeId");
        String kunafa=named(root,owner,"كنافة مفضلة",30000,600,null,true);
        String burger=named(root,owner,"برغر مفضل",10000,900,null,true);
        String juice=named(root,owner,"عصير عادي",5000,100,null,true);
        String pending=named(root,owner,"منتج معلّق",1000,20,null,false);
        var m=claimedMember(root,plan(root,"مفضلة "+UUID.randomUUID(),6,true));String member=login(m.phone(),OK_PIN).access();
        String saraPhone=nextPhone();
        var made=call("POST","/api/v1/member/family-accounts",Map.of("requestId",UUID.randomUUID(),"name","سارة","phone",saraPhone,"pin",OK_PIN_2),member);
        assertEquals(201,made.status(),made.json().toString());String sara=login(saraPhone,OK_PIN_2).access();
        String list="/api/v1/member/products?storeId="+store,mine=list+"&favouritesOnly=true",favourite="/api/v1/member/products/%s/favourite";

        // Guests and partners have no favourites; the public list stays open and carries no flag.
        assertEquals(401,call("GET",list,null,null).status());
        assertEquals(401,call("PUT",favourite.formatted(kunafa),null,null).status());
        assertEquals(401,call("DELETE",favourite.formatted(kunafa),null,null).status());
        assertEquals(403,call("GET",list,null,owner.access()).status());
        assertEquals(403,call("PUT",favourite.formatted(kunafa),null,owner.access()).status());
        assertEquals(403,call("DELETE",favourite.formatted(kunafa),null,owner.access()).status());
        var open=call("GET","/api/v1/public/products?storeId="+store,null,null);
        assertEquals(3,open.json().path("total").asLong());
        for(var item:open.json().path("items"))assertTrue(item.path("favourite").isMissingNode()||item.path("favourite").isNull(),"guests get no flag");

        // Nothing marked yet: the member list is the public one with every flag false.
        var before=call("GET",list+"&sort=PRICE_ASC",null,member);
        assertEquals(200,before.status(),before.json().toString());assertEquals(3,before.json().path("total").asLong());
        assertEquals(List.of("عصير عادي","برغر مفضل","كنافة مفضلة"),names(before));
        assertEquals(Set.of(false),new HashSet<>(favouriteFlags(before).values()));
        assertEquals(4500,before.json().path("items").get(0).path("memberPriceAmount").asLong(),"the same items as the public list");
        assertEquals(0,call("GET",mine,null,member).json().path("total").asLong());

        // Marking twice is one favourite, and each account has its own.
        assertEquals(204,call("PUT",favourite.formatted(kunafa),null,member).status());
        assertEquals(204,call("PUT",favourite.formatted(kunafa),null,member).status());
        assertEquals(204,call("PUT",favourite.formatted(juice),null,member).status());
        assertEquals(204,call("PUT",favourite.formatted(burger),null,sara).status());
        assertEquals(1,jdbc.queryForObject("SELECT count(*) FROM product_favourites WHERE product_id=?",Integer.class,kunafa));
        var flags=new LinkedHashMap<String,Boolean>();flags.put("عصير عادي",true);flags.put("برغر مفضل",false);flags.put("كنافة مفضلة",true);
        assertEquals(flags,favouriteFlags(call("GET",list+"&sort=PRICE_ASC",null,member)));
        assertEquals(List.of("عصير عادي","كنافة مفضلة"),names(call("GET",mine+"&sort=PRICE_ASC",null,member)));
        assertEquals(List.of("برغر مفضل"),names(call("GET",mine,null,sara)));
        assertEquals(Map.of("برغر مفضل",true),favouriteFlags(call("GET",mine,null,sara)));

        // The favourites keep every filter, the paging and the recommended order of the day.
        var recommended=call("GET",mine+"&sort=RECOMMENDED",null,member);
        assertEquals(200,recommended.status(),recommended.json().toString());assertEquals(2,recommended.json().path("total").asLong());
        assertEquals(Set.of("عصير عادي","كنافة مفضلة"),new HashSet<>(names(recommended)));
        assertEquals(Set.of(true),new HashSet<>(favouriteFlags(recommended).values()));
        assertEquals(3,call("GET",list+"&sort=RECOMMENDED",null,member).json().path("total").asLong());
        assertEquals(List.of("كنافة مفضلة"),names(call("GET",mine+"&q="+enc("كُنافه"),null,member)));
        assertEquals(List.of("عصير عادي"),names(call("GET",mine+"&maxPrice=5000",null,member)));
        var paged=call("GET",mine+"&sort=PRICE_ASC&limit=1&offset=1",null,member);
        assertEquals(2,paged.json().path("total").asLong());assertEquals(List.of("كنافة مفضلة"),names(paged));
        for(String bad:List.of("&sort=CHEAPEST","&limit=51","&offset=-1")){
            var refused=call("GET",mine+bad,null,member);
            assertEquals(400,refused.status(),bad);assertEquals("INVALID_QUERY",refused.text("code"),bad);
        }

        // Only a product members can see is marked.
        for(String id:List.of(pending,UUID.randomUUID().toString())){
            var refused=call("PUT",favourite.formatted(id),null,member);
            assertEquals(404,refused.status(),id);assertEquals("PRODUCT_NOT_FOUND",refused.text("code"),id);
        }
        assertEquals(400,call("PUT",favourite.formatted("not-an-id"),null,member).status());

        // A favourite the partner hides leaves the list and cannot be marked; shown again, it is a favourite again.
        call("PUT","/api/v1/partner/products/"+juice+"/published",Map.of("published",false),owner.access());
        assertEquals(List.of("كنافة مفضلة"),names(call("GET",mine,null,member)));
        assertEquals("PRODUCT_NOT_FOUND",call("PUT",favourite.formatted(juice),null,sara).text("code"));
        call("PUT","/api/v1/partner/products/"+juice+"/published",Map.of("published",true),owner.access());
        assertEquals(2,call("GET",mine,null,member).json().path("total").asLong());

        // Dropping is always possible and repeating it changes nothing.
        call("PUT","/api/v1/partner/products/"+juice+"/published",Map.of("published",false),owner.access());
        assertEquals(204,call("DELETE",favourite.formatted(juice),null,member).status(),"also while it is hidden");
        assertEquals(204,call("DELETE",favourite.formatted(juice),null,member).status());
        assertEquals(204,call("DELETE",favourite.formatted(UUID.randomUUID()),null,member).status());
        call("PUT","/api/v1/partner/products/"+juice+"/published",Map.of("published",true),owner.access());
        assertEquals(List.of("كنافة مفضلة"),names(call("GET",mine,null,member)));
        assertEquals(false,favouriteFlags(call("GET",list,null,member)).get("عصير عادي"));

        // A deleted product is gone from the favourites; a suspended store hides the rest.
        assertEquals(204,call("DELETE","/api/v1/partner/products/"+kunafa,null,owner.access()).status());
        assertEquals(0,call("GET",mine,null,member).json().path("total").asLong());
        assertEquals("PRODUCT_NOT_FOUND",call("PUT",favourite.formatted(kunafa),null,member).text("code"));
        assertEquals(204,call("PUT","/api/v1/partner/stores/"+store+"/status",Map.of("status","SUSPENDED"),owner.access()).status());
        assertEquals(0,call("GET",mine,null,sara).json().path("total").asLong());
        assertEquals("PRODUCT_NOT_FOUND",call("PUT",favourite.formatted(burger),null,member).text("code"));

        // Removing the family account removes its favourites.
        assertEquals(1,jdbc.queryForObject("SELECT count(*) FROM product_favourites WHERE product_id=?",Integer.class,burger));
        assertEquals(204,call("DELETE","/api/v1/member/family-accounts/"+made.text("id"),null,member).status());
        assertEquals(0,jdbc.queryForObject("SELECT count(*) FROM product_favourites WHERE product_id=?",Integer.class,burger));
    }
    /** A partner with its own unique store name, so a list narrowed by q holds only this test's stores. */
    Partner partnerNamed(String storeName) throws Exception {
        String root=superAccess(),phone=nextPhone();var body=registration(phone);body.put("storeName",storeName);
        var created=call("POST","/api/v1/admin/partners",body,root);assertEquals(201,created.status(),created.json().toString());activate(root,created);
        var auth=login(phone,"048291");assertEquals(200,auth.status());return new Partner(auth.access(),created);
    }
    Map<String,Boolean> storeFlags(Response page){
        var out=new LinkedHashMap<String,Boolean>();
        for(var n:page.json().path("items")){assertTrue(n.path("favourite").isBoolean(),"the member list always tells");out.put(n.path("name").asString(),n.path("favourite").asBoolean());}
        return out;
    }
    List<String> partnerIds(Response page){
        var out=new ArrayList<String>();
        for(var n:page.json().path("partnerIds"))out.add(n.asString());
        return out;
    }
    @Test void migrationV40AddsThePartnerFavouritesTableWithItsKeysAndReverseIndex() throws Exception {
        assertEquals(3,rows("SELECT COUNT(*) FROM information_schema.columns WHERE table_name='partner_favourites' AND column_name IN ('account_id','partner_id','created_at')"));
        assertEquals(2,rows("SELECT COUNT(*) FROM information_schema.table_constraints WHERE table_name='partner_favourites' AND constraint_type='FOREIGN KEY'"));
        assertEquals(1,rows("SELECT COUNT(*) FROM pg_indexes WHERE tablename='partner_favourites' AND indexname='partner_favourites_ix_partner'"));
        // The primary key is the account and the partner: marking twice is one row, and a row needs both to exist.
        String account=account(AccountRole.MEMBER).id().toString(),partner=partner().created().text("partnerId");
        String insert="INSERT INTO partner_favourites(account_id,partner_id,created_at) VALUES (?,?,now())";
        jdbc.update(insert,account,partner);
        assertThrows(Exception.class,()->jdbc.update(insert,account,partner),"one row per account and partner");
        assertThrows(Exception.class,()->jdbc.update(insert,account,UUID.randomUUID().toString()),"the partner must exist");
        assertThrows(Exception.class,()->jdbc.update(insert,UUID.randomUUID().toString(),partner),"the account must exist");
        jdbc.update("DELETE FROM partner_favourites WHERE account_id=?",account);
    }
    @Test void membersAndFamilyAccountsMarkPartnerFavouritesAndTheStoresListNarrowsToTheirOwn() throws Exception {
        String root=superAccess(),token=UUID.randomUUID().toString().substring(0,8);
        var one=partnerNamed("مفضل "+token+" أ");var two=partnerNamed("مفضل "+token+" ب");var three=partnerNamed("مفضل "+token+" ج");
        String oneId=one.created().text("partnerId"),twoId=two.created().text("partnerId"),threeId=three.created().text("partnerId");
        var second=call("POST","/api/v1/partner/stores",storeBody("مفضل "+token+" أ فرع"),one.access());assertEquals(201,second.status(),second.json().toString());
        var m=claimedMember(root,plan(root,"مفضلة الشركاء "+UUID.randomUUID(),6,true));String member=login(m.phone(),"048291").access();
        String saraPhone=nextPhone();
        var made=call("POST","/api/v1/member/family-accounts",Map.of("requestId",UUID.randomUUID(),"name","سارة","phone",saraPhone,"pin","135790"),member);
        assertEquals(201,made.status(),made.json().toString());String sara=login(saraPhone,"135790").access();
        String list="/api/v1/member/stores?sort=NAME&limit=50&q="+enc("مفضل "+token),mine=list+"&favouritesOnly=true",favourite="/api/v1/member/partners/%s/favourite";

        // Guests and partners have no favourites; the public list stays open and carries no flag.
        assertEquals(401,call("GET",list,null,null).status());
        assertEquals(401,call("PUT",favourite.formatted(oneId),null,null).status());
        assertEquals(401,call("DELETE",favourite.formatted(oneId),null,null).status());
        assertEquals(403,call("GET",list,null,one.access()).status());
        assertEquals(403,call("PUT",favourite.formatted(oneId),null,one.access()).status());
        assertEquals(403,call("DELETE",favourite.formatted(oneId),null,one.access()).status());
        var open=call("GET","/api/v1/public/stores?sort=NAME&limit=50&q="+enc("مفضل "+token),null,null);
        assertEquals(4,open.json().path("total").asLong());
        for(var item:open.json().path("items"))assertFalse(item.has("favourite"),"the public list is unchanged: no flag at all");

        // Nothing marked yet: the member list is the public one with every flag false.
        var before=call("GET",list,null,member);
        assertEquals(200,before.status(),before.json().toString());assertEquals(4,before.json().path("total").asLong());
        assertEquals(storeIds(open),storeIds(before),"the same stores in the same order as the public list");
        assertEquals(Set.of(false),new HashSet<>(storeFlags(before).values()));
        assertEquals(0,call("GET",mine,null,member).json().path("total").asLong());

        // The favourite is on the partner: both stores of it, none of the others. Marking twice is one favourite.
        assertEquals(204,call("PUT",favourite.formatted(oneId),null,member).status());
        assertEquals(204,call("PUT",favourite.formatted(oneId),null,member).status());
        assertEquals(204,call("PUT",favourite.formatted(threeId),null,member).status());
        assertEquals(204,call("PUT",favourite.formatted(twoId),null,sara).status());
        assertEquals(1,rows("SELECT COUNT(*) FROM partner_favourites WHERE partner_id=?",oneId));
        var flags=new LinkedHashMap<String,Boolean>();flags.put("مفضل "+token+" أ",true);flags.put("مفضل "+token+" أ فرع",true);flags.put("مفضل "+token+" ب",false);flags.put("مفضل "+token+" ج",true);
        assertEquals(flags,storeFlags(call("GET",list,null,member)));
        var onlyMine=call("GET",mine,null,member);
        assertEquals(3,onlyMine.json().path("total").asLong());assertEquals(Set.of(true),new HashSet<>(storeFlags(onlyMine).values()));
        assertEquals(List.of("مفضل "+token+" ب"),names(call("GET",mine,null,sara)),"a family account has its own list");
        assertEquals(List.of("مفضل "+token+" ب"),names(call("GET",list+"&favouritesOnly=true",null,sara)));
        assertEquals(Set.of(false),new HashSet<>(storeFlags(call("GET",list,null,member)).entrySet().stream().filter(e->e.getKey().endsWith(" ب")).map(Map.Entry::getValue).toList()),"the holder did not mark what the family account did");

        // The ids of the favourites: the account's own, ordered by the id as text, whatever the partner's status.
        String idsRoute="/api/v1/member/partner-favourites";
        assertEquals(401,call("GET",idsRoute,null,null).status());
        assertEquals(403,call("GET",idsRoute,null,one.access()).status());
        var mineIds=call("GET",idsRoute,null,member);
        assertEquals(200,mineIds.status(),mineIds.json().toString());
        assertEquals(List.of(oneId,threeId).stream().sorted().toList(),partnerIds(mineIds),"the holder's own favourites, ordered by the id as text");
        assertEquals(List.of(twoId),partnerIds(call("GET",idsRoute,null,sara)),"a family account has its own list");

        // Favourites keep every filter, the paging and the explicit orders. Each URL below states every parameter once
        // (a repeated query parameter would be read as the first value, or joined with a comma for text).
        String stores="/api/v1/member/stores?favouritesOnly=true",found=enc("مفضل "+token);
        var seen=new HashSet<String>();
        for(int at=0;at<3;at++){
            var page=call("GET",stores+"&q="+found+"&sort=NAME&limit=1&offset="+at,null,member);
            assertEquals(200,page.status(),page.json().toString());
            assertEquals(3,page.json().path("total").asLong());assertEquals(1,page.json().path("items").size());seen.addAll(names(page));
        }
        assertEquals(Set.of("مفضل "+token+" أ","مفضل "+token+" أ فرع","مفضل "+token+" ج"),seen,"the pages of one favourite store each cover the favourites");
        assertEquals(List.of("مفضل "+token+" ج"),names(call("GET",stores+"&q="+enc("مفضل "+token+" ج"),null,member)),"a narrower search");
        assertEquals(3,call("GET",stores+"&q="+found+"&sort=DISCOUNT_DESC",null,member).json().path("total").asLong());
        assertEquals(0,call("GET",stores+"&q="+found+"&tier=GOLD",null,member).json().path("total").asLong());
        for(String bad:List.of("sort=CHEAPEST","limit=51","offset=-1","tier=PLATINUM")){
            var refused=call("GET",stores+"&"+bad,null,member);
            assertEquals(400,refused.status(),bad);assertEquals("INVALID_QUERY",refused.text("code"),bad);
        }

        // Only a partner members can see is marked.
        var unknown=call("PUT",favourite.formatted(UUID.randomUUID()),null,member);
        assertEquals(404,unknown.status());assertEquals("PARTNER_NOT_FOUND",unknown.text("code"));
        assertEquals(400,call("PUT",favourite.formatted("not-an-id"),null,member).status());
        String pendingPhone=nextPhone();var pending=create(root,pendingPhone);assertEquals(201,pending.status());
        assertEquals("PARTNER_NOT_FOUND",call("PUT",favourite.formatted(pending.text("partnerId")),null,member).text("code"),"a pending partner is not listed");

        // A favourite that is suspended leaves the list and cannot be marked; active again, it is a favourite again.
        assertEquals(204,call("PUT","/api/v1/partner/stores/"+three.created().text("storeId")+"/status",Map.of("status","SUSPENDED"),three.access()).status());
        assertEquals(2,call("GET",mine,null,member).json().path("total").asLong(),"its only store is suspended");
        assertEquals("PARTNER_NOT_FOUND",call("PUT",favourite.formatted(threeId),null,sara).text("code"));
        assertEquals(204,call("PUT","/api/v1/partner/stores/"+three.created().text("storeId")+"/status",Map.of("status","ACTIVE"),three.access()).status());
        assertEquals(3,call("GET",mine,null,member).json().path("total").asLong());

        // Dropping is always possible and repeating it changes nothing.
        assertEquals(204,call("PUT","/api/v1/partner/stores/"+three.created().text("storeId")+"/status",Map.of("status","SUSPENDED"),three.access()).status());
        assertEquals(204,call("DELETE",favourite.formatted(threeId),null,member).status(),"also while it is suspended");
        assertEquals(204,call("DELETE",favourite.formatted(threeId),null,member).status());
        assertEquals(204,call("DELETE",favourite.formatted(UUID.randomUUID()),null,member).status());
        assertEquals(204,call("PUT","/api/v1/partner/stores/"+three.created().text("storeId")+"/status",Map.of("status","ACTIVE"),three.access()).status());
        assertEquals(2,call("GET",mine,null,member).json().path("total").asLong());
        assertEquals(false,storeFlags(call("GET",list,null,member)).get("مفضل "+token+" ج"));

        // A terminated partner is gone from the list; the member can still drop it.
        assertEquals(204,call("POST","/api/v1/admin/partners/"+twoId+"/termination",Map.of("reason","إغلاق نهائي"),root).status());
        assertEquals(0,call("GET",mine,null,sara).json().path("total").asLong());
        assertEquals("PARTNER_NOT_FOUND",call("PUT",favourite.formatted(twoId),null,member).text("code"));
        assertEquals(List.of(twoId),partnerIds(call("GET",idsRoute,null,sara)),"the ids keep a terminated partner until it is dropped");
        assertEquals(204,call("DELETE",favourite.formatted(twoId),null,sara).status());
        assertEquals(List.of(),partnerIds(call("GET",idsRoute,null,sara)));
        assertEquals(0,rows("SELECT COUNT(*) FROM partner_favourites WHERE partner_id=?",twoId));

        // Removing the family account removes its favourites; the holder's stay.
        assertEquals(204,call("PUT",favourite.formatted(threeId),null,sara).status());
        assertEquals(1,rows("SELECT COUNT(*) FROM partner_favourites WHERE account_id=?",made.text("id")));
        assertEquals(204,call("DELETE","/api/v1/member/family-accounts/"+made.text("id"),null,member).status());
        assertEquals(0,rows("SELECT COUNT(*) FROM partner_favourites WHERE account_id=?",made.text("id")));
        assertEquals(1,rows("SELECT COUNT(*) FROM partner_favourites WHERE account_id=?",m.id().toString()));
    }
    @Test void completingAnAccountDeletionErasesThePartnerFavouritesOfTheMemberOnly() throws Exception {
        String root=superAccess();var owner=partner();String partnerId=owner.created().text("partnerId");
        var m=claimedMember(root,plan(root,"حذف المفضلة "+UUID.randomUUID(),6,true));var other=claimedMember(root,plan(root,"يبقى "+UUID.randomUUID(),6,true));
        String path="/api/v1/member/partners/"+partnerId+"/favourite";
        assertEquals(204,call("PUT",path,null,login(m.phone(),"048291").access()).status());
        assertEquals(204,call("PUT",path,null,login(other.phone(),"048291").access()).status());
        assertEquals(2,rows("SELECT COUNT(*) FROM partner_favourites WHERE partner_id=?",partnerId));
        String id=processingDeletion(root,m);
        var done=deletionStep(root,id,"completion");assertEquals(200,done.status(),done.json().toString());
        assertEquals(0,rows("SELECT COUNT(*) FROM partner_favourites WHERE account_id=?",m.id()));
        assertEquals(1,rows("SELECT COUNT(*) FROM partner_favourites WHERE account_id=?",other.id()),"another member keeps its own");
    }
    @Test void homeTopDiscountsShowOnlyEligibleProductsOncePerPartnerAndTheSearchSortsByPercent() throws Exception {
        String root=superAccess();var owner=partner();String store=owner.created().text("storeId");
        named(root,owner,"خصم تلقائي",10000,200,null,true);
        for(var spec:List.of(new Object[]{"خصم قوي 95",1000L,false,null,true},new Object[]{"نافد 99",200L,true,0,true},new Object[]{"معلّق 99",200L,false,null,false})){
            var body=productBody(20000,(Long)spec[1],400,(Boolean)spec[2],(Integer)spec[3]);body.put("name",spec[0]);
            var created=createProduct(owner,UUID.randomUUID(),body);assertEquals(201,created.status(),created.json().toString());
            if((Boolean)spec[4])assertEquals("APPROVED",call("POST","/api/v1/admin/catalog/products/"+created.text("id")+"/approve",null,root).text("reviewStatus"));
        }
        var sorted=call("GET","/api/v1/public/products?storeId="+store+"&sort=DISCOUNT_PERCENT_DESC",null,null);
        assertEquals(200,sorted.status(),sorted.json().toString());
        int dropped=CACHE.invalidations;
        call("GET","/api/v1/public/home/top-discounts",null,null);call("GET","/api/v1/public/home/top-discounts",null,null);
        assertEquals(dropped,CACHE.invalidations,"reading never drops the list");
        var late=productBody(20000,400L,400,false,null);late.put("name","خصم أقوى 98");
        var lateId=createProduct(owner,UUID.randomUUID(),late).text("id");
        assertEquals(dropped,CACHE.invalidations,"a product waiting for review is not on the list");
        assertFalse(call("GET","/api/v1/public/home/top-discounts",null,null).json().toString().contains("خصم أقوى 98"));
        call("POST","/api/v1/admin/catalog/products/"+lateId+"/approve",null,root);
        assertEquals(dropped+1,CACHE.invalidations,"an approval drops the stored list once, after its commit");
        assertEquals("خصم أقوى 98",call("GET","/api/v1/public/home/top-discounts?limit=1",null,null).json().path("items").get(0).path("name").asString(),"and the next request shows it");
        call("PUT","/api/v1/partner/products/"+lateId+"/published",Map.of("published",false),owner.access());
        assertEquals(dropped+2,CACHE.invalidations,"hiding a product drops it");
        assertEquals(409,call("PUT","/api/v1/partner/products/"+lateId,Map.of("expectedVersion",0,"product",late),owner.access()).status());
        assertEquals(dropped+2,CACHE.invalidations,"a refused, rolled-back edit drops nothing");
        assertEquals(204,call("DELETE","/api/v1/partner/products/"+lateId,null,owner.access()).status());
        assertEquals(dropped+3,CACHE.invalidations,"so does deleting it");
        assertEquals(List.of("خصم قوي 95","خصم تلقائي"),names(sorted),"the sold-out and the pending 99% are not listed");
        var best=sorted.json().path("items").get(0);
        assertEquals(95,best.path("discountPercent").asInt());assertEquals("7f0b1c1e-0001-4a00-8000-000000000001",best.path("categoryId").asString());

        for(String query:List.of("","?cityId="+CITY,"?cityId="+OTHER_CITY,"?cityId="+UUID.randomUUID())){
            var top=call("GET","/api/v1/public/home/top-discounts"+query,null,null);
            assertEquals(200,top.status(),top.json().toString());
            var items=top.json().path("items");assertTrue(items.size()>=1&&items.size()<=8,query);
            var stores=new HashSet<String>();var mine=new ArrayList<tools.jackson.databind.JsonNode>();
            for(var item:items){
                assertTrue(stores.add(item.path("storeId").asString()),"one product per partner "+query);
                assertTrue(item.path("discountPercent").asInt()>=5,query);assertFalse(item.path("featured").asBoolean());
                if(item.path("storeId").asString().equals(store))mine.add(item);
            }
            assertEquals(1,mine.size(),"95% is the strongest eligible discount there is, so this partner holds one of the fixed places of its pool "+query);
            assertEquals("خصم قوي 95",mine.getFirst().path("name").asString(),"not the sold-out or the pending 99%");
            assertEquals(1000,mine.getFirst().path("memberPriceAmount").asLong());assertEquals(20000,mine.getFirst().path("priceAmount").asLong());
            assertEquals(95,mine.getFirst().path("discountPercent").asInt());assertEquals(400,mine.getFirst().path("points").asLong());
            assertFalse(mine.getFirst().path("categoryName").asString().isBlank());assertEquals("SYP",mine.getFirst().path("currency").asString());
        }
        assertEquals("خصم قوي 95",call("GET","/api/v1/public/home/top-discounts?limit=1",null,null).json().path("items").get(0).path("name").asString());
        assertEquals("INVALID_QUERY",call("GET","/api/v1/public/home/top-discounts?limit=9",null,null).text("code"));
        call("GET","/api/v1/public/home/top-discounts",null,null);int beforeSuspension=CACHE.invalidations;
        assertEquals(204,call("PUT","/api/v1/partner/stores/"+store+"/status",Map.of("status","SUSPENDED"),owner.access()).status());
        assertEquals(beforeSuspension+1,CACHE.invalidations,"suspending a store drops the stored list");
        for(var item:call("GET","/api/v1/public/home/top-discounts",null,null).json().path("items"))assertNotEquals(store,item.path("storeId").asString(),"a suspended store disappears");
    }
    static String enc(String value){return java.net.URLEncoder.encode(value,java.nio.charset.StandardCharsets.UTF_8);}
    @Test void imagesAreReencodedAtMostFourAndSendTheProductBackToReview() throws Exception {
        String root=superAccess();var owner=partner();
        String id=createProduct(owner,UUID.randomUUID(),productBody(5000,null,100,false,null)).text("id");
        call("POST","/api/v1/admin/catalog/products/"+id+"/approve",null,root);
        var notImage=upload(owner.access(),id,"hello, not an image".getBytes());
        assertEquals(400,notImage.status());assertEquals("IMAGE_TYPE_NOT_ALLOWED",notImage.text("code"));
        var first=upload(owner.access(),id,png(2400,600));
        assertEquals(200,first.status(),first.json().toString());assertEquals("PENDING",first.text("reviewStatus"));
        String url=first.json().path("images").get(0).path("url").asString();
        assertTrue(url.startsWith("/api/v1/public/images/products/"+id+"/"));
        var served=client.send(HttpRequest.newBuilder(URI.create("http://127.0.0.1:"+port+url)).build(),HttpResponse.BodyHandlers.ofByteArray());
        assertEquals(200,served.statusCode());
        var image=javax.imageio.ImageIO.read(new java.io.ByteArrayInputStream(served.body()));
        assertEquals(1200,image.getWidth(),"resized to 1200 px");assertEquals(300,image.getHeight());
        assertEquals((byte)0xff,served.body()[0],"re-encoded as JPEG");
        for(int i=0;i<3;i++)assertEquals(200,upload(owner.access(),id,png(50,50)).status());
        var fifth=upload(owner.access(),id,png(50,50));
        assertEquals(409,fifth.status());assertEquals("TOO_MANY_IMAGES",fifth.text("code"));
        String cover=first.json().path("images").get(0).path("id").asString();
        var removed=call("DELETE","/api/v1/partner/products/"+id+"/images/"+cover,null,owner.access());
        assertEquals(3,removed.json().path("images").size());assertEquals(0,removed.json().path("images").get(0).path("position").asInt());
        assertEquals(404,client.send(HttpRequest.newBuilder(URI.create("http://127.0.0.1:"+port+url)).build(),HttpResponse.BodyHandlers.ofByteArray()).statusCode());
        var other=partner();
        assertEquals(404,upload(other.access(),id,png(50,50)).status(),"another partner cannot touch the product");
    }
    @Test void reviewNeedsTheGrantReasonsAndTheRightStateWhileEmployeesStayInTheirStores() throws Exception {
        String root=superAccess();var owner=partner();var other=partner();
        String id=createProduct(owner,UUID.randomUUID(),productBody(8000,null,160,false,null)).text("id");
        var admin=login(account(AccountRole.ADMIN));
        assertEquals(403,call("GET","/api/v1/admin/catalog/products?status=PENDING",null,admin.access()).status());
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("catalog.review")).status());
        assertTrue(call("GET","/api/v1/admin/catalog/products?status=PENDING",null,admin.access()).json().toString().contains(id));
        assertEquals(400,call("POST","/api/v1/admin/catalog/products/"+id+"/reject",Map.of("reason"," "),admin.access()).status());
        var hideEarly=call("POST","/api/v1/admin/catalog/products/"+id+"/hide",Map.of("reason","مخالف"),admin.access());
        assertEquals(409,hideEarly.status());assertEquals("PRODUCT_NOT_APPROVED",hideEarly.text("code"));
        var rejected=call("POST","/api/v1/admin/catalog/products/"+id+"/reject",Map.of("reason","الصورة غير واضحة"),admin.access());
        assertEquals("REJECTED",rejected.text("reviewStatus"));assertEquals("الصورة غير واضحة",rejected.text("reviewReason"));
        assertEquals(409,call("POST","/api/v1/admin/catalog/products/"+id+"/approve",null,admin.access()).status());

        String reader=nextPhone(),writer=nextPhone();
        assertEquals(201,employee(owner,reader,Set.of("catalog.read")).status());
        assertEquals(201,employee(owner,writer,Set.of("catalog.read","catalog.submit")).status());
        var r=login(reader,EMPLOYEE_PIN);var w=login(writer,EMPLOYEE_PIN);
        String store="/api/v1/partner/stores/"+owner.created().text("storeId")+"/products";
        assertEquals(200,call("GET",store,null,r.access()).status());
        assertEquals(403,call("POST",store,Map.of("requestId",UUID.randomUUID(),"product",productBody(1000,null,20,false,null)),r.access()).status());
        assertEquals(201,call("POST",store,Map.of("requestId",UUID.randomUUID(),"product",productBody(1000,null,20,false,null)),w.access()).status());
        var foreign=call("GET","/api/v1/partner/stores/"+other.created().text("storeId")+"/products",null,w.access());
        assertEquals(404,foreign.status());assertEquals("STORE_NOT_FOUND",foreign.text("code"));
        assertEquals(404,call("GET",store,null,other.access()).status());
        var categories=call("GET","/api/v1/public/product-categories",null,null);
        assertEquals(200,categories.status());assertEquals(21,categories.json().size());
    }

    @Test void base64CardCodesFromThePrintedBarcodeAreStockedSoldAndClaimed() throws Exception {
        String root=superAccess(),planId=plan(root,"بطاقة مطبوعة "+UUID.randomUUID(),6,true),phone=nextPhone();
        String code=Base64.getEncoder().encodeToString(UUID.randomUUID().toString().getBytes()).substring(0,22)+"+/==";
        var stocked=call("POST","/api/v1/admin/member-cards/batches",Map.of("batchLabel","PDF417","codes",List.of(code)),root);
        assertEquals(1,stocked.json().path("added").asInt(),stocked.json().toString());
        assertEquals(200,sell(root,UUID.randomUUID(),phone,code,planId).status());
        assertEquals(200,claim(code,phone,OK_PIN).status());
        assertEquals(200,login(phone,OK_PIN).status());
    }

    @Test void aCardNotInStockIsRecordedAtTheSaleButASoldCardStaysRefused() throws Exception {
        String root=superAccess(),planId=plan(root,"بيع مباشر "+UUID.randomUUID(),6,true),phone=nextPhone();
        String code="Kp"+UUID.randomUUID().toString().replace("-","").substring(0,14)+"+Q==";
        var sold=sell(root,UUID.randomUUID(),phone,code,planId);
        assertEquals(200,sold.status(),sold.json().toString());
        assertEquals("ASSIGNED",jdbc.queryForObject("SELECT status FROM member_cards WHERE code=?",String.class,code));
        assertEquals("بيع مباشر",jdbc.queryForObject("SELECT batch_label FROM member_cards WHERE code=?",String.class,code));
        var again=sell(root,UUID.randomUUID(),nextPhone(),code,planId);
        assertEquals(409,again.status());assertEquals("CARD_NOT_AVAILABLE",again.text("code"));
        assertEquals(200,claim(code,phone,OK_PIN).status());
    }

    // ---- point of sale (plan decisions 6-17, 39-41, 70-73) ----
    String approvedProduct(String root,Partner owner,long price,long points,Integer stock) throws Exception {
        var created=createProduct(owner,UUID.randomUUID(),productBody(price,null,points,stock!=null,stock));
        assertEquals(201,created.status(),created.json().toString());
        assertEquals("APPROVED",call("POST","/api/v1/admin/catalog/products/"+created.text("id")+"/approve",null,root).text("reviewStatus"));
        return created.text("id");
    }
    Response scanMember(String access,Partner owner,String code) throws Exception {
        return call("POST","/api/v1/partner/sales/scans",Map.of("storeId",owner.created().text("storeId"),"code",code),access);
    }
    @Autowired com.jovx.api.membership.service.MembershipReminders reminders;
    @Test void membersHearAboutTheirMembershipAndMayMuteAKindForPushOnly() throws Exception {
        String root=superAccess();String planId=plan(root,"تذكير "+UUID.randomUUID(),6,true);
        var m=claimedMember(root,planId);var member=login(m.phone(),OK_PIN);
        assertFalse(kind(inbox(member.access()),"MEMBERSHIP_RENEWED").isMissingNode(),"the sale greets the member");

        var prefs=call("GET","/api/v1/notifications/preferences",null,member.access());
        assertEquals(200,prefs.status());
        var kinds=new HashSet<String>();for(var p:prefs.json())kinds.add(p.path("kind").asString());
        assertTrue(kinds.containsAll(Set.of("SALE_RECEIPT","MEMBERSHIP_EXPIRING","MEMBER_MESSAGE")));
        assertFalse(kinds.contains("LOW_BALANCE"),"partner kinds are not offered to members");
        assertEquals("UNKNOWN_NOTIFICATION_KIND",call("PUT","/api/v1/notifications/preferences",Map.of("kind","LOW_BALANCE","muted",true),member.access()).text("code"));
        var muted=call("PUT","/api/v1/notifications/preferences",Map.of("kind","MEMBERSHIP_RENEWED","muted",true),member.access());
        assertEquals(200,muted.status());
        boolean on=false;for(var p:muted.json())if("MEMBERSHIP_RENEWED".equals(p.path("kind").asString()))on=p.path("muted").asBoolean();
        assertTrue(on);

        assertEquals(200,call("POST","/api/v1/admin/members/"+m.id()+"/renewals",Map.of("requestId",UUID.randomUUID(),"planId",planId,
            "payment",Map.of("method","CASH")),root).status());
        long renewals=0;for(var n:inbox(member.access()).path("items"))if("MEMBERSHIP_RENEWED".equals(n.path("kind").asString()))renewals++;
        assertEquals(2,renewals,"a muted kind still reaches the inbox");
        while(dispatcher.dispatchDue()>0){}
        assertEquals(2,jdbc.queryForObject("SELECT COUNT(*) FROM notification_outbox o JOIN notifications n ON n.id=o.notification_id"
            +" WHERE n.account_id=? AND n.kind='MEMBERSHIP_RENEWED' AND o.last_error='MUTED'",Integer.class,m.id()),"but never as a push");

        var zone=ZoneId.of("Asia/Damascus");
        var inAWeek=TIME.instant().atZone(zone).toLocalDate().plusDays(7).atTime(18,0).atZone(zone).toInstant();
        jdbc.update("UPDATE members SET expires_at=? WHERE account_id=?",java.sql.Timestamp.from(inAWeek),m.id());
        assertTrue(reminders.run()>=1);
        assertTrue(kind(inbox(member.access()),"MEMBERSHIP_EXPIRING").path("title").asString().contains("7 أيام"));
        assertEquals(0,jdbc.queryForObject("SELECT COUNT(*) FROM membership_expiry_reminders WHERE member_account_id=? AND stage='D0'",Integer.class,m.id()));
        int again=reminders.run();
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM membership_expiry_reminders WHERE member_account_id=?",Integer.class,m.id()),
            "a rerun the same day reminds nobody twice ("+again+")");
    }
    @Test void administrationMessagesMembersKeepsAHistoryAndOldNotificationsAreCleanedUp() throws Exception {
        String root=superAccess();var m=claimedMember(root,plan(root,"رسالة "+UUID.randomUUID(),6,true));
        var member=login(m.phone(),OK_PIN);var owner=partner();
        var admin=login(account(AccountRole.ADMIN));
        Map<String,Object> body=new HashMap<>(Map.of("requestId",UUID.randomUUID(),"audience","MEMBERS","title","عرض","body","خصم إضافي اليوم"));
        assertEquals(403,call("POST","/api/v1/admin/messages",body,admin.access()).status());
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("notification.manage")).status());
        var wrong=new HashMap<String,Object>(body);wrong.put("requestId",UUID.randomUUID());wrong.put("partnerId",owner.created().text("partnerId"));
        assertEquals("INVALID_AUDIENCE",call("POST","/api/v1/admin/messages",wrong,admin.access()).text("code"));
        var sent=call("POST","/api/v1/admin/messages",body,admin.access());
        assertEquals(201,sent.status(),sent.json().toString());assertTrue(sent.json().path("recipients").asInt()>=1);
        assertEquals("خصم إضافي اليوم",kind(inbox(member.access()),"MEMBER_MESSAGE").path("body").asString());
        assertTrue(kind(inbox(owner.access()),"MEMBER_MESSAGE").isMissingNode(),"partners do not get member messages");
        var history=call("GET","/api/v1/admin/messages",null,admin.access());
        boolean listed=false;
        for(var h:history.json())listed|="MEMBERS".equals(h.path("audience").asString())&&"خصم إضافي اليوم".equals(h.path("body").asString());
        assertTrue(listed,"the history lists the member message");
        assertEquals(200,call("GET","/api/v1/admin/notification-stats",null,admin.access()).status());
        var size=call("GET","/api/v1/admin/messages/audience?audience=MEMBERS",null,admin.access());
        assertEquals(200,size.status(),size.json().toString());assertTrue(size.json().path("accounts").asInt()>=1);
        assertEquals("MEMBERS",size.json().path("audience").asString());
        assertEquals(403,call("GET","/api/v1/admin/messages/audience?audience=MEMBERS",null,member.access()).status(),"a member cannot ask");
        assertEquals(400,call("GET","/api/v1/admin/messages/audience?audience=EVERYONE",null,admin.access()).status());
        try {
            assertEquals(200,call("PUT","/api/v1/admin/notification-settings",Map.of("changes",List.of(Map.of("kind","MEMBER_MESSAGE","enabled",false))),root).status());
            var silent=new HashMap<String,Object>(body);silent.put("requestId",UUID.randomUUID());
            for(int i=0;i<2;i++)assertEquals(0,call("POST","/api/v1/admin/messages",silent,admin.access()).json().path("recipients").asInt(),"a switched-off kind reaches nobody, and says so");
        } finally {
            call("PUT","/api/v1/admin/notification-settings",Map.of("changes",List.of(Map.of("kind","MEMBER_MESSAGE","enabled",true))),root);
        }

        String id=kind(inbox(member.access()),"MEMBER_MESSAGE").path("id").asString();
        jdbc.update("UPDATE notifications SET created_at=? WHERE id=?",java.sql.Timestamp.from(TIME.instant().minus(Duration.ofDays(91))),id);
        assertTrue(dispatcher.purge()>=1);
        assertEquals(0,jdbc.queryForObject("SELECT COUNT(*) FROM notifications WHERE id=?",Integer.class,id),"90 days of history are kept");
    }
    @Test void suspendingAPartnerStopsItsTeamAtOnceAndTerminationIsFinalAndSuperAdminOnly() throws Exception {
        String root=superAccess();var owner=partner();String partnerId=owner.created().text("partnerId");
        String ownerPhone=jdbc.queryForObject("SELECT phone_e164 FROM users WHERE id=?",String.class,owner.created().text("accountId"));
        String staffPhone=nextPhone();employee(owner,staffPhone,Set.of("member.scan"));var staff=login(staffPhone,EMPLOYEE_PIN);
        var admin=login(account(AccountRole.ADMIN));String path=partnerPath(owner)+"/status";
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("partner.create")).status());
        assertEquals(403,call("PUT",path,Map.of("status","SUSPENDED","reason","مخالفة"),admin.access()).status(),"partner.create does not suspend");
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("partner.suspend")).status());
        assertEquals("REASON_REQUIRED",call("PUT",path,Map.of("status","SUSPENDED"),admin.access()).text("code"));
        assertEquals(204,call("PUT",path,Map.of("status","SUSPENDED","reason","مخالفة"),admin.access()).status());
        assertEquals(401,session(owner.access()).status(),"the partner stops at once");
        assertEquals(401,session(staff.access()).status(),"and so does its team");
        assertEquals(401,login(ownerPhone,OK_PIN).status());
        var detail=call("GET",partnerPath(owner),null,admin.access());
        assertEquals("SUSPENDED",detail.text("status"));assertEquals("مخالفة",detail.text("statusReason"));
        assertEquals(0,call("GET","/api/v1/public/products?storeId="+owner.created().text("storeId"),null,null).json().path("total").asLong());

        assertEquals(204,call("PUT",path,Map.of("status","ACTIVE"),admin.access()).status());
        assertEquals(200,login(ownerPhone,OK_PIN).status(),"reactivation restores login");

        assertEquals(403,call("POST",partnerPath(owner)+"/termination",Map.of("reason","إغلاق"),admin.access()).status());
        assertEquals(400,call("POST",partnerPath(owner)+"/termination",Map.of("reason"," "),root).status());
        assertEquals(204,call("POST",partnerPath(owner)+"/termination",Map.of("reason","إغلاق نهائي"),root).status());
        assertEquals("PARTNER_TERMINATED",call("PUT",path,Map.of("status","ACTIVE"),admin.access()).text("code"));
        assertEquals(401,login(ownerPhone,OK_PIN).status());
        assertEquals("TERMINATED",jdbc.queryForObject("SELECT status FROM partner_owners WHERE id=?",String.class,partnerId));
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM partner_events WHERE partner_id=? AND action='PARTNER_TERMINATED'",Integer.class,partnerId));
    }
    @Test void administrationSeesAPartnerTeamAndOnlyItLiftsItsOwnSuspension() throws Exception {
        String root=superAccess();var owner=partner();String staffPhone=nextPhone();
        String staffId=employee(owner,staffPhone,Set.of("member.scan")).text("userId");
        var staff=login(staffPhone,EMPLOYEE_PIN);var admin=login(account(AccountRole.ADMIN));
        String list=partnerPath(owner)+"/employees",status=list+"/"+staffId+"/status";
        assertEquals(403,call("GET",list,null,admin.access()).status());
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("partner.store.manage")).status());
        var team=call("GET",list,null,admin.access());
        assertEquals(200,team.status());assertEquals(staffId,team.json().get(0).path("userId").asString());
        assertEquals(403,call("PUT",status,Map.of("status","SUSPENDED","reason","شكوى"),admin.access()).status(),"reading is not suspending");
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("partner.suspend")).status());
        assertEquals(204,call("PUT",status,Map.of("status","SUSPENDED","reason","شكوى"),admin.access()).status());
        assertEquals(401,session(staff.access()).status());
        var seen=call("GET","/api/v1/partner/employees",null,owner.access()).json().get(0);
        assertTrue(seen.path("suspendedByAdministration").asBoolean());assertEquals("شكوى",seen.path("administrationReason").asString());
        var refused=call("PUT","/api/v1/partner/employees/"+staffId+"/status",Map.of("status","ACTIVE"),owner.access());
        assertEquals(409,refused.status());assertEquals("EMPLOYEE_SUSPENDED_BY_ADMINISTRATION",refused.text("code"));
        assertEquals(204,call("PUT",status,Map.of("status","ACTIVE"),admin.access()).status());
        assertEquals(200,login(staffPhone,EMPLOYEE_PIN).status());
        assertFalse(call("GET","/api/v1/partner/employees",null,owner.access()).json().get(0).path("suspendedByAdministration").asBoolean());
    }
    @Test void thePointsReportShowsWhatEachPartnerBoughtGaveAndRefundedInThePeriod() throws Exception {
        String root=superAccess();var owner=partner();String partnerId=owner.created().text("partnerId");
        var m=claimedMember(root,plan(root,"تقرير "+UUID.randomUUID(),6,true));
        walletPost("/api/v1/admin/wallets/"+partnerId+"/topups",root,10000,UUID.randomUUID(),"CASH");
        String product=approvedProduct(root,owner,10000,200,null);
        String kept=sellProducts(owner.access(),UUID.randomUUID(),scanMember(owner.access(),owner,m.code()).text("scanId"),product,2).text("id");
        String undone=sellProducts(owner.access(),UUID.randomUUID(),scanMember(owner.access(),owner,m.code()).text("scanId"),product,1).text("id");
        var member=login(m.phone(),OK_PIN);
        String req=call("POST","/api/v1/partner/sales/"+undone+"/cancellation",Map.of(),owner.access()).json().path("cancellation").path("id").asString();
        assertEquals(200,call("POST","/api/v1/member/cancellations/"+req+"/accept",null,member.access()).status());
        String refund=walletPost("/api/v1/partner/wallet/refunds",owner.access(),1000,UUID.randomUUID(),"CASH").text("id");
        assertEquals(200,call("POST","/api/v1/admin/wallets/requests/"+refund+"/approve",Map.of("payoutMethod","CASH"),root).status());
        assertNotNull(kept);

        var admin=login(account(AccountRole.ADMIN));
        assertEquals(403,call("GET","/api/v1/admin/wallets/report",null,admin.access()).status());
        var report=call("GET","/api/v1/admin/wallets/report",null,root);
        assertEquals(200,report.status(),report.json().toString());
        JsonNode row=null;for(var r:report.json().path("rows"))if(partnerId.equals(r.path("partnerId").asString()))row=r;
        assertNotNull(row);
        assertEquals(10000,row.path("bought").asLong());
        assertEquals(400,row.path("granted").asLong(),"the cancelled sale is netted out");
        assertEquals(1000,row.path("refunded").asLong());
        assertEquals(8600,row.path("balance").asLong());
        String today=TIME.instant().atZone(ZoneId.of("Asia/Damascus")).toLocalDate().toString();
        assertEquals(today,report.text("to"));
        String yesterday=TIME.instant().atZone(ZoneId.of("Asia/Damascus")).toLocalDate().minusDays(1).toString();
        var earlier=call("GET","/api/v1/admin/wallets/report?from="+yesterday+"&to="+yesterday,null,root);
        for(var r:earlier.json().path("rows"))if(partnerId.equals(r.path("partnerId").asString()))assertEquals(0,r.path("bought").asLong());
        assertEquals("INVALID_PERIOD",call("GET","/api/v1/admin/wallets/report?from="+today+"&to="+yesterday,null,root).text("code"));
    }
    Response cancel(String access,String saleId) throws Exception {
        return call("POST","/api/v1/partner/sales/"+saleId+"/cancellation",Map.of("reason","خطأ في الكمية"),access);
    }
    String requestId(Response sale){return sale.json().path("cancellation").path("id").asString();}
    @Test void anAcceptedCancellationMovesPointsBackRestoresStockAndLeavesTheReports() throws Exception {
        String root=superAccess();var owner=partner();String partnerId=owner.created().text("partnerId");
        var m=claimedMember(root,plan(root,"إلغاء "+UUID.randomUUID(),6,true));
        String product=approvedProduct(root,owner,10000,200,5);
        walletPost("/api/v1/admin/wallets/"+partnerId+"/topups",root,10000,UUID.randomUUID(),"CASH");
        var member=login(m.phone(),OK_PIN);
        var sale=sellProducts(owner.access(),UUID.randomUUID(),scanMember(owner.access(),owner,m.code()).text("scanId"),product,2);
        String saleId=sale.text("id");
        assertEquals(9600,walletBalance(partnerId));assertEquals(400,memberPoints(m.id()));assertEquals("COMPLETED",sale.text("status"));

        var asked=cancel(owner.access(),saleId);
        assertEquals(201,asked.status(),asked.json().toString());
        assertEquals("PENDING",asked.json().path("cancellation").path("status").asString());
        assertEquals("خطأ في الكمية",asked.json().path("cancellation").path("reason").asString());
        assertEquals("CANCEL_ALREADY_PENDING",cancel(owner.access(),saleId).text("code"));
        var waiting=call("GET","/api/v1/member/cancellations",null,member.access());
        assertEquals(1,waiting.json().size());assertEquals(saleId,waiting.json().get(0).path("id").asString());
        assertEquals(9600,walletBalance(partnerId),"nothing moves before the member answers");

        String request=requestId(asked);
        var other=claimedMember(root,plan(root,"آخر "+UUID.randomUUID(),6,true));
        assertEquals(404,call("POST","/api/v1/member/cancellations/"+request+"/accept",null,login(other.phone(),OK_PIN).access()).status());
        assertEquals(403,call("POST","/api/v1/member/cancellations/"+request+"/accept",null,owner.access()).status());

        var done=call("POST","/api/v1/member/cancellations/"+request+"/accept",null,member.access());
        assertEquals(200,done.status(),done.json().toString());
        assertEquals("CANCELLED",done.text("status"));assertEquals("ACCEPTED",done.json().path("cancellation").path("status").asString());
        assertEquals(10000,walletBalance(partnerId));assertEquals(0,memberPoints(m.id()));
        assertEquals(5,jdbc.queryForObject("SELECT stock FROM products WHERE id=?",Integer.class,product));
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM wallet_ledger WHERE partner_id=? AND kind='SALE_POINTS_RETURNED' AND delta=400 AND reference_id=?",
            Integer.class,partnerId,saleId));
        boolean returned=false;
        for(var e:call("GET","/api/v1/member/points/history",null,member.access()).json())
            returned|="SALE_CANCELLED".equals(e.path("kind").asString())&&e.path("delta").asLong()==-400;
        assertTrue(returned,"the points leave the member with their own movement");

        var again=call("POST","/api/v1/member/cancellations/"+request+"/accept",null,member.access());
        assertEquals(200,again.status());assertEquals(10000,walletBalance(partnerId),"a repeated accept moves nothing");
        assertEquals("CANCEL_REQUEST_CLOSED",call("POST","/api/v1/member/cancellations/"+request+"/reject",null,member.access()).text("code"));
        assertEquals("SALE_ALREADY_CANCELLED",cancel(owner.access(),saleId).text("code"));

        var summary=call("GET","/api/v1/partner/sales/summary?days=1",null,owner.access());
        assertEquals(0,summary.json().path("sales").asLong(),"cancelled sales leave the reports");
        assertEquals(1,summary.json().path("daily").size(),"one bar for today");
        assertEquals(0,summary.json().path("daily").get(0).path("netAmount").asLong());
        assertEquals(1,call("GET","/api/v1/partner/sales?status=CANCELLED&days=1",null,owner.access()).json().size());
        assertEquals(0,call("GET","/api/v1/partner/sales?status=COMPLETED",null,owner.access()).json().size());
        assertEquals("INVALID_QUERY",call("GET","/api/v1/partner/sales?status=PAID",null,owner.access()).text("code"));
        assertEquals("INVALID_PERIOD",call("GET","/api/v1/partner/sales?days=2",null,owner.access()).text("code"));
        var purchases=call("GET","/api/v1/member/purchases",null,member.access()).json();
        assertEquals(0,purchases.path("totalSavings").asLong());
        assertEquals("CANCELLED",purchases.path("items").get(0).path("status").asString(),"history still shows it");
    }
    @Test void cancellationWindowsShortPointsRejectionAndTheSellerRule() throws Exception {
        String root=superAccess();var owner=partner();String partnerId=owner.created().text("partnerId");
        var m=claimedMember(root,plan(root,"مهلة "+UUID.randomUUID(),6,true));
        walletPost("/api/v1/admin/wallets/"+partnerId+"/topups",root,100000,UUID.randomUUID(),"CASH");
        var member=login(m.phone(),OK_PIN);
        String cashierPhone=nextPhone();assertEquals(201,employee(owner,cashierPhone,Set.of("member.scan","sale.confirm","sale.free")).status());
        var cashier=login(cashierPhone,EMPLOYEE_PIN);
        String product=approvedProduct(root,owner,10000,200,null);

        String ownerSale=sellProducts(owner.access(),UUID.randomUUID(),scanMember(owner.access(),owner,m.code()).text("scanId"),product,1).text("id");
        String cashierSale=sellProducts(cashier.access(),UUID.randomUUID(),scanMember(cashier.access(),owner,m.code()).text("scanId"),product,1).text("id");
        var notYours=cancel(cashier.access(),ownerSale);
        assertEquals(403,notYours.status());assertEquals("SALE_NOT_YOURS",notYours.text("code"));
        var mine=cancel(cashier.access(),cashierSale);assertEquals(201,mine.status(),mine.json().toString());

        var rejected=call("POST","/api/v1/member/cancellations/"+requestId(mine)+"/reject",null,member.access());
        assertEquals("REJECTED",rejected.json().path("cancellation").path("status").asString());assertEquals("COMPLETED",rejected.text("status"));
        assertEquals(400,memberPoints(m.id()));

        jdbc.update("UPDATE points_accounts SET balance=100 WHERE member_account_id=?",m.id());
        var short_=call("POST","/api/v1/member/cancellations/"+requestId(cancel(owner.access(),cashierSale))+"/accept",null,member.access());
        assertEquals(409,short_.status());assertEquals("INSUFFICIENT_MEMBER_POINTS",short_.text("code"),"spent points block the cancellation");
        assertEquals(100,memberPoints(m.id()));

        TIME.advance(Duration.ofHours(24).plusMinutes(1));
        member=login(m.phone(),OK_PIN);
        String ownerPhone=jdbc.queryForObject("SELECT phone_e164 FROM users WHERE id=?",String.class,owner.created().text("accountId"));
        owner=new Partner(login(ownerPhone,OK_PIN).access(),owner.created());
        var waiting=call("GET","/api/v1/member/cancellations",null,member.access());
        assertEquals(200,waiting.status());
        assertEquals(0,waiting.json().size(),"the member's 24 hours passed");
        var receipt=call("GET","/api/v1/partner/sales/"+cashierSale,null,owner.access());
        assertEquals("EXPIRED",receipt.json().path("cancellation").path("status").asString());
        var late=cancel(owner.access(),ownerSale);
        assertEquals(409,late.status());assertEquals("CANCEL_WINDOW_CLOSED",late.text("code"),"24 hours after the sale");
    }
    Response event(String access,String notification,String type,Map<String,Object> metadata) throws Exception {
        var body=new HashMap<String,Object>();body.put("eventType",type);body.put("metadata",metadata);
        return call("POST","/api/v1/notifications/"+notification+"/events",body,access);
    }
    long eventCount(String root,String type) throws Exception {
        var stats=call("GET","/api/v1/admin/notification-stats",null,root);assertEquals(200,stats.status(),stats.json().toString());
        return stats.json().path("events").path(type).asLong();
    }
    @Test void theRecipientReportsEachEventOnceAndCleanupRemovesThemWithTheNotification() throws Exception {
        String root=superAccess();var m=claimedMember(root,plan(root,"أحداث "+UUID.randomUUID(),6,true));
        var member=login(m.phone(),OK_PIN);var owner=partner();
        String id=kind(inbox(member.access()),"MEMBERSHIP_RENEWED").path("id").asString();
        long opened=eventCount(root,"opened"),clicked=eventCount(root,"clicked"),arrived=eventCount(root,"destinationOpened");
        long unread=inbox(member.access()).path("unread").asLong();

        assertEquals("NOTIFICATION_NOT_FOUND",event(owner.access(),id,"OPENED",null).text("code"));
        assertEquals("NOTIFICATION_NOT_FOUND",event(member.access(),UUID.randomUUID().toString(),"OPENED",null).text("code"));
        assertEquals(204,event(member.access(),id,"OPENED",Map.of("source","push","position",1,"cold",true)).status());
        assertEquals(204,event(member.access(),id,"OPENED",Map.of("source","inbox")).status(),"a repeat is accepted");
        assertEquals(204,event(member.access(),id,"CLICKED",null).status());
        // Control characters and four-byte text near the caps still pass the database check.
        var wide=new LinkedHashMap<String,Object>();
        for(String key:List.of("a","b","c","d"))wide.put(key,"\u0001".repeat(30));
        wide.put("e","😀".repeat(60));
        assertEquals(204,event(member.access(),id,"DESTINATION_OPENED",wide).status());

        assertEquals(3,rows("SELECT COUNT(*) FROM notification_events WHERE notification_id=?",id));
        assertEquals(1,rows("SELECT COUNT(*) FROM notification_events WHERE notification_id=? AND event_type='OPENED'"
            +" AND metadata->>'source'='push' AND metadata->>'cold'='true'",id),"the first report wins");
        assertEquals(unread,inbox(member.access()).path("unread").asLong(),"events never mark a notification read");
        assertEquals(opened+1,eventCount(root,"opened"));assertEquals(clicked+1,eventCount(root,"clicked"));
        assertEquals(arrived+1,eventCount(root,"destinationOpened"));
        assertThrows(org.springframework.dao.DataAccessException.class,()->jdbc.update(
            "INSERT INTO notification_events(notification_id,event_type,occurred_at) VALUES (?,'CONVERTED',now())",id));
        assertThrows(org.springframework.dao.DataAccessException.class,()->jdbc.update(
            "UPDATE notification_events SET metadata='[]'::jsonb WHERE notification_id=?",id));

        jdbc.update("UPDATE notifications SET created_at=? WHERE id=?",
            java.sql.Timestamp.from(TIME.instant().minus(Duration.ofDays(91))),id);
        assertEquals(opened,eventCount(root,"opened"),"older notifications leave the 7 day statistics");
        assertTrue(dispatcher.purge()>=1);
        assertEquals(0,rows("SELECT COUNT(*) FROM notification_events WHERE notification_id=?",id));
        assertEquals("NOTIFICATION_NOT_FOUND",event(member.access(),id,"OPENED",null).text("code"));
    }
    @Test void concurrentReportsOfOneEventKeepOneRow() throws Exception {
        String root=superAccess();var m=claimedMember(root,plan(root,"تزامن "+UUID.randomUUID(),6,true));
        var member=login(m.phone(),OK_PIN);
        String id=kind(inbox(member.access()),"MEMBERSHIP_RENEWED").path("id").asString();
        var pool=Executors.newFixedThreadPool(4);
        try {
            var calls=new ArrayList<Callable<Integer>>();
            for(int i=0;i<8;i++)calls.add(()->event(member.access(),id,"OPENED",null).status());
            for(var done:pool.invokeAll(calls))assertEquals(204,done.get());
        } finally {pool.shutdownNow();}
        assertEquals(1,rows("SELECT COUNT(*) FROM notification_events WHERE notification_id=?",id));
    }
    JsonNode kind(JsonNode box,String kind){
        for(var n:box.path("items"))if(kind.equals(n.path("kind").asString()))return n;
        return box.path("missing-"+kind);
    }
    JsonNode inbox(String access) throws Exception {
        var r=call("GET","/api/v1/notifications",null,access);assertEquals(200,r.status(),r.json().toString());return r.json();
    }
    @Test void aSaleNotifiesTheMemberInTheSameTransactionAndTheSwitchStopsIt() throws Exception {
        String root=superAccess();var owner=partner();String partnerId=owner.created().text("partnerId");
        var m=claimedMember(root,plan(root,"إشعار "+UUID.randomUUID(),6,true));
        var member=login(m.phone(),OK_PIN);
        String product=approvedProduct(root,owner,10000,200,null);
        // The membership sale already greeted the member; read it so only sale notifications count below.
        assertEquals(204,call("POST","/api/v1/notifications/read-all",null,member.access()).status());
        int before=inbox(member.access()).path("items").size();

        var refused=sellProducts(owner.access(),UUID.randomUUID(),scanMember(owner.access(),owner,m.code()).text("scanId"),product,1);
        assertEquals("INSUFFICIENT_WALLET_BALANCE",refused.text("code"));
        assertEquals(before,inbox(member.access()).path("items").size(),"a failed sale leaves no notification");

        walletPost("/api/v1/admin/wallets/"+partnerId+"/topups",root,10000,UUID.randomUUID(),"CASH");
        String saleId=sellProducts(owner.access(),UUID.randomUUID(),scanMember(owner.access(),owner,m.code()).text("scanId"),product,1).text("id");
        var box=inbox(member.access());
        assertEquals(1,box.path("unread").asLong());
        var n=kind(box,"SALE_RECEIPT");
        assertEquals("SALE_RECEIPT",n.path("kind").asString());assertEquals(saleId,n.path("data").path("saleId").asString());
        assertEquals("لقد حصلت على 200 نقطة.",n.path("body").asString(),"the points only; the amounts are on the receipt");
        assertEquals("9000",n.path("data").path("paid").asString());
        assertEquals(204,call("PUT","/api/v1/devices/token",Map.of("token","device-"+UUID.randomUUID(),"platform","ANDROID"),member.access()).status());
        assertEquals(204,call("POST","/api/v1/notifications/"+n.path("id").asString()+"/read",null,member.access()).status());
        assertEquals(0,inbox(member.access()).path("unread").asLong());
        assertEquals(404,call("POST","/api/v1/notifications/"+n.path("id").asString()+"/read",null,owner.access()).status(),"another account's notification");

        while(dispatcher.dispatchDue()>0){}
        assertEquals("SKIPPED",jdbc.queryForObject("SELECT status FROM notification_outbox WHERE notification_id=?",String.class,n.path("id").asString()));
        assertEquals("PUSH_NOT_CONFIGURED",jdbc.queryForObject("SELECT last_error FROM notification_outbox WHERE notification_id=?",String.class,n.path("id").asString()));

        var admin=login(account(AccountRole.ADMIN));
        assertEquals(403,call("PUT","/api/v1/admin/notification-settings",Map.of("changes",List.of(Map.of("kind","SALE_RECEIPT","enabled",false))),admin.access()).status());
        try {
            var off=call("PUT","/api/v1/admin/notification-settings",Map.of("changes",List.of(Map.of("kind","SALE_RECEIPT","enabled",false))),root);
            assertEquals(200,off.status(),off.json().toString());
            assertEquals("UNKNOWN_NOTIFICATION_KIND",call("PUT","/api/v1/admin/notification-settings",Map.of("changes",List.of(Map.of("kind","NOPE","enabled",false))),root).text("code"));
            sellProducts(owner.access(),UUID.randomUUID(),scanMember(owner.access(),owner,m.code()).text("scanId"),product,1);
            assertEquals(before+1,inbox(member.access()).path("items").size(),"a switched-off kind is not raised");
        } finally {
            call("PUT","/api/v1/admin/notification-settings",Map.of("changes",List.of(Map.of("kind","SALE_RECEIPT","enabled",true))),root);
        }
        String employeePhone=nextPhone();employee(owner,employeePhone,Set.of("member.scan"));
        assertEquals(403,call("GET","/api/v1/notifications",null,login(employeePhone,EMPLOYEE_PIN).access()).status(),"employees get no notifications");
    }
    @Test void partnerHearsAboutReviewsWalletDecisionsLowBalanceAndAdministrationMessages() throws Exception {
        String root=superAccess();var owner=partner();String partnerId=owner.created().text("partnerId");
        String product=approvedProduct(root,owner,10000,200,null);
        var reviewed=kind(inbox(owner.access()),"PRODUCT_REVIEWED");
        assertEquals(product,reviewed.path("data").path("productId").asString());

        String topup=walletPost("/api/v1/partner/wallet/topups",owner.access(),5000,UUID.randomUUID(),"CASH").text("id");
        assertEquals(200,call("POST","/api/v1/admin/wallets/requests/"+topup+"/reject",Map.of("reason","لم يصل المبلغ"),root).status());
        assertTrue(kind(inbox(owner.access()),"WALLET_REQUEST_RESULT").path("body").asString().contains("لم يصل المبلغ"));

        int alerted=lowBalance.run();
        assertTrue(alerted>=1);
        assertFalse(kind(inbox(owner.access()),"LOW_BALANCE").isMissingNode());
        assertEquals(0,lowBalance.run(),"once a day");

        var admin=login(account(AccountRole.ADMIN));UUID request=UUID.randomUUID();
        var body=Map.of("requestId",request,"partnerId",partnerId,"title","صيانة","body","توقف قصير الليلة");
        assertEquals(403,call("POST","/api/v1/admin/partner-messages",body,admin.access()).status());
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("notification.manage")).status());
        var sent=call("POST","/api/v1/admin/partner-messages",body,admin.access());
        assertEquals(201,sent.status(),sent.json().toString());assertEquals(1,sent.json().path("recipients").asInt());
        assertEquals(1,call("POST","/api/v1/admin/partner-messages",body,admin.access()).json().path("recipients").asInt());
        long messages=0;for(var n:inbox(owner.access()).path("items"))if("ADMIN_MESSAGE".equals(n.path("kind").asString()))messages++;
        assertEquals(1,messages,"a retried request sends nothing twice");
        assertEquals(204,call("POST","/api/v1/notifications/read-all",null,owner.access()).status());
        assertEquals(0,inbox(owner.access()).path("unread").asLong());
    }
    Response sellProducts(String access,UUID request,String scanId,String productId,int quantity) throws Exception {
        return call("POST","/api/v1/partner/sales",Map.of("requestId",request,"scanId",scanId,"kind","PRODUCTS",
            "lines",List.of(Map.of("productId",productId,"quantity",quantity))),access);
    }
    Response sellFree(String access,UUID request,String scanId,long gross,Object percent,Object points) throws Exception {
        var body=new LinkedHashMap<String,Object>();body.put("requestId",request);body.put("scanId",scanId);body.put("kind","FREE");
        body.put("grossAmount",gross);body.put("discountPercent",percent);body.put("points",points);
        return call("POST","/api/v1/partner/sales",body,access);
    }
    long memberPoints(String memberId){
        var rows=jdbc.queryForList("SELECT balance FROM points_accounts WHERE member_account_id=?",Long.class,memberId);
        return rows.isEmpty()?0:rows.getFirst();
    }

    @Test void aMembersCartReservesNothingIsShownToTheSellerAndIsClearedByTheSale() throws Exception {
        String root=superAccess();var owner=partner();String partnerId=owner.created().text("partnerId");
        var m=claimedMember(root,plan(root,"سلة "+UUID.randomUUID(),6,true));
        String product=approvedProduct(root,owner,10000,200,5);
        assertEquals(201,walletPost("/api/v1/admin/wallets/"+partnerId+"/topups",root,10000,UUID.randomUUID(),"CASH").status());
        String member=login(m.phone(),OK_PIN).access();
        String item="/api/v1/member/cart/items/"+product;

        var added=call("PUT",item,Map.of("quantity",1),member);
        assertEquals(200,added.status(),added.json().toString());
        assertEquals(200,call("PUT",item,Map.of("quantity",2),member).status());
        var cart=call("GET","/api/v1/member/cart",null,member);
        assertEquals(1,cart.json().path("stores").size());
        var lines=cart.json().path("stores").get(0).path("items");
        assertEquals(1,lines.size(),"adding the same product again sets its quantity");
        assertEquals(2,lines.get(0).path("quantity").asInt());assertEquals(9000,lines.get(0).path("memberPrice").asLong());
        assertEquals(5,jdbc.queryForObject("SELECT stock FROM products WHERE id=?",Integer.class,product),"nothing is reserved");

        assertEquals(200,call("DELETE",item,null,member).status());
        assertEquals(0,call("GET","/api/v1/member/cart",null,member).json().path("stores").size());
        assertEquals(200,call("PUT",item,Map.of("quantity",2),member).status());

        String token=call("POST","/api/v1/member/scan-token",null,member).text("token");
        var scan=scanMember(owner.access(),owner,token);
        assertEquals(201,scan.status(),scan.json().toString());
        assertEquals(1,scan.json().path("cart").size(),"the seller sees what the buyer asked for");
        assertEquals(2,scan.json().path("cart").get(0).path("quantity").asInt());

        var sale=sellProducts(owner.access(),UUID.randomUUID(),scan.text("scanId"),product,2);
        assertEquals(201,sale.status(),sale.json().toString());
        assertEquals(0,call("GET","/api/v1/member/cart",null,member).json().path("stores").size(),"sold, so no longer asked for");
    }
    @Test void productInvoiceDebitsTheWalletCreditsTheMemberAndTakesStockOnce() throws Exception {
        String root=superAccess();var owner=partner();String partnerId=owner.created().text("partnerId");
        var m=claimedMember(root,plan(root,"نقطة بيع "+UUID.randomUUID(),6,true));
        String product=approvedProduct(root,owner,10000,200,5);
        assertEquals(201,walletPost("/api/v1/admin/wallets/"+partnerId+"/topups",root,10000,UUID.randomUUID(),"CASH").status());
        var member=login(m.phone(),OK_PIN);
        String token=call("POST","/api/v1/member/scan-token",null,member.access()).text("token");

        var scan=scanMember(owner.access(),owner,token);
        assertEquals(201,scan.status(),scan.json().toString());
        assertEquals("عضو اختبار",scan.json().path("member").path("name").asString());
        assertTrue(scan.json().path("member").path("memberNumber").asString().startsWith("JVX-"));
        assertEquals(TIME.instant().plus(Duration.ofHours(24)),instantOf(scan,"expiresAt"));
        var reused=scanMember(owner.access(),owner,token);
        assertEquals(400,reused.status());assertEquals("MEMBER_SCAN_INVALID",reused.text("code"),"a QR works once");

        var picker=call("GET","/api/v1/partner/sales/stores/"+owner.created().text("storeId")+"/products",null,owner.access());
        assertEquals(1,picker.json().size());assertEquals(9000,picker.json().get(0).path("memberPrice").asLong());

        UUID request=UUID.randomUUID();
        var sale=sellProducts(owner.access(),request,scan.text("scanId"),product,2);
        assertEquals(201,sale.status(),sale.json().toString());
        assertEquals(20000,sale.json().path("grossAmount").asLong());assertEquals(18000,sale.json().path("netAmount").asLong());
        assertEquals(2000,sale.json().path("discountAmount").asLong(),"the member's saving");
        assertEquals(400,sale.json().path("points").asLong());
        assertEquals(9600,walletBalance(partnerId));assertEquals(400,memberPoints(m.id()));
        assertEquals(3,jdbc.queryForObject("SELECT stock FROM products WHERE id=?",Integer.class,product));
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM wallet_ledger WHERE partner_id=? AND kind='SALE_POINTS' AND delta=-400 AND reference_id=?",
            Integer.class,partnerId,sale.text("id")));

        var replay=sellProducts(owner.access(),request,scan.text("scanId"),product,2);
        assertEquals(sale.text("id"),replay.text("id"),"a retried submit returns the first sale");
        assertEquals(9600,walletBalance(partnerId),"and changes nothing");
        var different=sellProducts(owner.access(),request,scan.text("scanId"),product,1);
        assertEquals(409,different.status());assertEquals("REQUEST_ID_REUSED",different.text("code"));
        var second=sellProducts(owner.access(),UUID.randomUUID(),scan.text("scanId"),product,1);
        assertEquals(409,second.status());assertEquals("SCAN_ALREADY_USED",second.text("code"),"one scan, one invoice");

        var cardScan=scanMember(owner.access(),owner,m.code());
        assertEquals(201,cardScan.status(),"the printed card has no scan limit");
        assertEquals(0,sale.json().path("stockWarnings").size(),"a sale the stock covers carries no warning");

        var purchases=call("GET","/api/v1/member/purchases",null,member.access());
        assertEquals(200,purchases.status());assertEquals(2000,purchases.json().path("totalSavings").asLong());
        assertEquals(1,purchases.json().path("items").size());
        assertEquals(0,purchases.json().path("items").get(0).path("stockWarnings").size(),"warnings only come with the sale itself");
        assertEquals(2,purchases.json().path("items").get(0).path("lines").get(0).path("quantity").asInt());
        assertEquals("SALE",call("GET","/api/v1/member/points/history",null,member.access()).json().get(0).path("kind").asString());

        // Owner decision 2026-12-21: more than the stock is allowed; the stock stops at 0 and the partner is warned.
        UUID tooManyRequest=UUID.randomUUID();
        var tooMany=sellProducts(owner.access(),tooManyRequest,cardScan.text("scanId"),product,4);
        assertEquals(201,tooMany.status(),tooMany.json().toString());
        assertEquals(1,tooMany.json().path("stockWarnings").size());
        var warning=tooMany.json().path("stockWarnings").get(0);
        assertEquals(product,warning.path("productId").asString());assertEquals(4,warning.path("requested").asInt());
        assertEquals(3,warning.path("available").asInt());assertFalse(warning.path("name").asString().isBlank());
        assertEquals(0,jdbc.queryForObject("SELECT stock FROM products WHERE id=?",Integer.class,product),"never below zero");
        assertEquals(0,publicProducts(owner).json().size(),"and now sold out: no customer sees it");
        var picker2=call("GET","/api/v1/partner/sales/stores/"+owner.created().text("storeId")+"/products",null,owner.access());
        assertEquals(1,picker2.json().size(),"the point of sale still lists it");assertEquals(0,picker2.json().get(0).path("stock").asInt());
        assertTrue(picker2.json().get(0).path("outOfStock").asBoolean());
        var again=sellProducts(owner.access(),tooManyRequest,cardScan.text("scanId"),product,4);
        assertEquals(tooMany.text("id"),again.text("id"),"a retry returns the same sale");
        assertEquals(0,again.json().path("stockWarnings").size(),"the retry does not repeat the warnings");
        assertEquals(0,jdbc.queryForObject("SELECT stock FROM products WHERE id=?",Integer.class,product));
        var onZero=sellProducts(owner.access(),UUID.randomUUID(),scanMember(owner.access(),owner,m.code()).text("scanId"),product,2);
        assertEquals(201,onZero.status(),onZero.json().toString());
        assertEquals(0,onZero.json().path("stockWarnings").get(0).path("available").asInt(),"selling at zero is allowed too");
        assertEquals(0,jdbc.queryForObject("SELECT stock FROM products WHERE id=?",Integer.class,product));
    }
    String purchasesQuery(String access,String query) throws Exception {
        var r=call("GET","/api/v1/member/purchases"+query,null,access);assertEquals(200,r.status(),r.json().toString());return r.json().toString();
    }
    List<String> purchaseIds(JsonNode page){var ids=new ArrayList<String>();page.path("items").forEach(i->ids.add(i.path("id").asString()));return ids;}
    @Test void theMemberSearchesHisPurchasesByStoreAndProductNameInDamascusDaysAndSortsThem() throws Exception {
        String root=superAccess();var a=partner();var b=partner();
        var m=claimedMember(root,plan(root,"بحث "+UUID.randomUUID(),6,true));var member=login(m.phone(),OK_PIN);
        for(var owner:List.of(a,b))
            assertEquals(201,walletPost("/api/v1/admin/wallets/"+owner.created().text("partnerId")+"/topups",root,1000000,UUID.randomUUID(),"CASH").status());
        String product=approvedProduct(root,b,10000,200,null);
        var first=sellFree(a.access(),UUID.randomUUID(),scanMember(a.access(),a,m.code()).text("scanId"),100000,null,null);
        var second=sellProducts(b.access(),UUID.randomUUID(),scanMember(b.access(),b,m.code()).text("scanId"),product,3);
        var third=sellFree(a.access(),UUID.randomUUID(),scanMember(a.access(),a,m.code()).text("scanId"),50000,30,null);
        for(var s:List.of(first,second,third))assertEquals(201,s.status(),s.json().toString());
        String s1=first.text("id"),s2=second.text("id"),s3=third.text("id");
        jdbc.update("UPDATE partner_stores SET name=? WHERE id=?","مَطْعَمُ الأَمِير",a.created().text("storeId"));
        jdbc.update("UPDATE partner_stores SET name=? WHERE id=?","مقهى النخيل",b.created().text("storeId"));
        // Damascus is UTC+3: s1 is the first minutes of 2 December there, s2 the last of 1 December.
        jdbc.update("UPDATE sales SET created_at=? WHERE id=?",java.sql.Timestamp.from(Instant.parse("2026-12-01T21:30:00Z")),s1);
        jdbc.update("UPDATE sales SET created_at=? WHERE id=?",java.sql.Timestamp.from(Instant.parse("2026-12-01T20:30:00Z")),s2);
        jdbc.update("UPDATE sales SET created_at=? WHERE id=?",java.sql.Timestamp.from(Instant.parse("2026-12-05T10:00:00Z")),s3);

        var all=JSON.readTree(purchasesQuery(member.access(),""));
        assertEquals(List.of(s3,s1,s2),purchaseIds(all),"newest first by default");
        assertEquals(3,all.path("matching").asLong());
        long lifetime=all.path("totalSavings").asLong();assertEquals(3,all.path("purchases").asLong());
        String q="?q="+java.net.URLEncoder.encode("مطعم الامير",java.nio.charset.StandardCharsets.UTF_8);
        var store=JSON.readTree(purchasesQuery(member.access(),q));
        assertEquals(List.of(s3,s1),purchaseIds(store),"the store name, without diacritics and with a plain alef");
        assertEquals(2,store.path("matching").asLong());
        assertEquals(lifetime,store.path("totalSavings").asLong(),"the totals stay lifetime figures");
        assertEquals(3,store.path("purchases").asLong());
        assertEquals(List.of(s2),purchaseIds(JSON.readTree(purchasesQuery(member.access(),"?q=%D8%A8%D8%B1%D8%BA"))),"part of a product name");
        assertEquals(List.of(s2),purchaseIds(JSON.readTree(purchasesQuery(member.access(),"?q=%D8%A7%D9%84%D9%86%D8%AE%D9%8A%D9%84"))),"the partner's name");
        var none=JSON.readTree(purchasesQuery(member.access(),"?q=%25"));
        assertEquals(0,none.path("matching").asLong(),"% is a character, not a wildcard");assertEquals(0,none.path("items").size());
        assertEquals(3,JSON.readTree(purchasesQuery(member.access(),"?q=%D9%80")).path("matching").asLong(),"only tatweel filters nothing");

        assertEquals(List.of(s3,s1),purchaseIds(JSON.readTree(purchasesQuery(member.access(),"?from=2026-12-02"))));
        assertEquals(List.of(s2),purchaseIds(JSON.readTree(purchasesQuery(member.access(),"?to=2026-12-01"))));
        assertEquals(List.of(s1),purchaseIds(JSON.readTree(purchasesQuery(member.access(),"?from=2026-12-02&to=2026-12-02"))));
        assertEquals(List.of(s1),purchaseIds(JSON.readTree(purchasesQuery(member.access(),q+"&to=2026-12-04"))));

        assertEquals(List.of(s3,s1,s2),purchaseIds(JSON.readTree(purchasesQuery(member.access(),"?sort=SAVINGS_DESC"))),"15,000, 10,000, then 3 burgers");
        assertEquals(List.of(s1,s3,s2),purchaseIds(JSON.readTree(purchasesQuery(member.access(),"?sort=AMOUNT_DESC"))),"100,000, 50,000, 30,000");
        var paged=JSON.readTree(purchasesQuery(member.access(),"?sort=AMOUNT_DESC&offset=1&limit=1"));
        assertEquals(List.of(s3),purchaseIds(paged));assertEquals(3,paged.path("matching").asLong());

        var refused=call("GET","/api/v1/member/purchases?from=2026-12-03&to=2026-12-02",null,member.access());
        assertEquals(400,refused.status());assertEquals("INVALID_PERIOD",refused.text("code"));
        assertEquals("INVALID_QUERY",call("GET","/api/v1/member/purchases?sort=PRICE",null,member.access()).text("code"));
        var other=claimedMember(root,plan(root,"بحث آخر "+UUID.randomUUID(),6,true));
        var theirs=JSON.readTree(purchasesQuery(login(other.phone(),OK_PIN).access(),q));
        assertEquals(0,theirs.path("matching").asLong(),"only the reader's own sales");
    }
    @Test void freeSaleKeepsTheMinimumDiscountAndPointsAndAShortWalletChangesNothing() throws Exception {
        String root=superAccess();var owner=partner();String partnerId=owner.created().text("partnerId");
        var m=claimedMember(root,plan(root,"بيع حر "+UUID.randomUUID(),6,true));
        assertEquals(201,walletPost("/api/v1/admin/wallets/"+partnerId+"/topups",root,1000,UUID.randomUUID(),"CASH").status());
        String scan=scanMember(owner.access(),owner,m.code()).text("scanId");

        var short_=sellFree(owner.access(),UUID.randomUUID(),scan,100000,null,null);
        assertEquals(409,short_.status());assertEquals("INSUFFICIENT_WALLET_BALANCE",short_.text("code"));
        assertEquals(1000,walletBalance(partnerId));assertEquals(0,memberPoints(m.id()));
        assertNull(jdbc.queryForObject("SELECT consumed_at FROM sale_scans WHERE id=?",java.sql.Timestamp.class,scan),"the scan is still usable");

        assertEquals(201,walletPost("/api/v1/admin/wallets/"+partnerId+"/topups",root,10000,UUID.randomUUID(),"CASH").status());
        assertEquals("DISCOUNT_BELOW_MINIMUM",sellFree(owner.access(),UUID.randomUUID(),scan,100000,5,null).text("code"));
        assertEquals("POINTS_BELOW_MINIMUM",sellFree(owner.access(),UUID.randomUUID(),scan,100000,null,1999).text("code"));

        var defaults=sellFree(owner.access(),UUID.randomUUID(),scan,100000,null,null);
        assertEquals(201,defaults.status(),defaults.json().toString());
        assertEquals(10000,defaults.json().path("discountAmount").asLong(),"decision 6: 100,000 at 10%");
        assertEquals(90000,defaults.json().path("netAmount").asLong());assertEquals(2000,defaults.json().path("points").asLong());
        assertEquals(9000,walletBalance(partnerId));assertEquals(2000,memberPoints(m.id()));

        String next=scanMember(owner.access(),owner,m.code()).text("scanId");
        var raised=sellFree(owner.access(),UUID.randomUUID(),next,12345,15,300);
        assertEquals(201,raised.status());assertEquals(1852,raised.json().path("discountAmount").asLong(),"15% of 12,345 = 1,851.75");
        assertEquals(10493,raised.json().path("netAmount").asLong());assertEquals(300,raised.json().path("points").asLong());

        String late=scanMember(owner.access(),owner,m.code()).text("scanId");
        TIME.advance(Duration.ofMinutes(5));
        // Refused for its price, not its age: the seller has no time limit (owner decision 2026-12-29).
        assertEquals("DISCOUNT_BELOW_MINIMUM",sellFree(owner.access(),UUID.randomUUID(),late,1000,5,null).text("code"));

        var summary=call("GET","/api/v1/partner/sales/summary?days=7",null,owner.access());
        assertEquals(200,summary.status());assertEquals(2,summary.json().path("sales").asLong());
        assertEquals(1,summary.json().path("customers").asLong());assertEquals(2300,summary.json().path("points").asLong());
        assertEquals(7,summary.json().path("daily").size());
        assertEquals(2,summary.json().path("daily").get(6).path("sales").asLong(),"both sales are today, the last bar");
    }

    @Test void stoppedCardsAndEndedMembershipsCannotBuy() throws Exception {
        String root=superAccess();var owner=partner();
        var m=claimedMember(root,plan(root,"منتهية "+UUID.randomUUID(),6,true));
        assertEquals("MEMBER_SCAN_INVALID",scanMember(owner.access(),owner,"UNKNOWN-CARD-9").text("code"));
        assertEquals("MEMBER_SCAN_INVALID",scanMember(owner.access(),owner,"JX2.not-a-real-token").text("code"));
        String scan=scanMember(owner.access(),owner,m.code()).text("scanId");
        assertEquals(204,call("POST","/api/v1/admin/members/"+m.id()+"/card/suspension",null,root).status());
        assertEquals("CARD_NOT_ACTIVE",scanMember(owner.access(),owner,m.code()).text("code"));
        assertEquals("CARD_NOT_ACTIVE",sellFree(owner.access(),UUID.randomUUID(),scan,1000,null,null).text("code"),"checked again at the sale");

        var other=claimedMember(root,plan(root,"منتهية 2 "+UUID.randomUUID(),6,true));
        TIME.advance(Duration.ofDays(200));
        var later=partner();
        var ended=scanMember(later.access(),later,other.code());
        assertEquals(409,ended.status());assertEquals("MEMBERSHIP_EXPIRED",ended.text("code"));
    }

    @Test void employeesSellOnlyWithTheirGrantsInTheirStoresAndReadOnlyTheirScope() throws Exception {
        String root=superAccess();var owner=partner();String partnerId=owner.created().text("partnerId");
        var m=claimedMember(root,plan(root,"كاشير "+UUID.randomUUID(),6,true));
        String product=approvedProduct(root,owner,5000,100,null);
        assertEquals(201,walletPost("/api/v1/admin/wallets/"+partnerId+"/topups",root,5000,UUID.randomUUID(),"CASH").status());
        String phone=nextPhone();
        assertEquals(201,employee(owner,phone,Set.of("member.scan","sale.confirm","sale.read.own")).status());
        String cashier=login(phone,EMPLOYEE_PIN).access();

        var context=call("GET","/api/v1/partner/sales/context",null,cashier);
        assertEquals(200,context.status());
        assertTrue(context.json().path("can").path("scan").asBoolean());assertTrue(context.json().path("can").path("sellProducts").asBoolean());
        assertFalse(context.json().path("can").path("freeSale").asBoolean());assertFalse(context.json().path("can").path("reports").asBoolean());
        assertEquals(1,context.json().path("stores").size());

        String scan=scanMember(cashier,owner,m.code()).text("scanId");
        assertEquals(403,sellFree(cashier,UUID.randomUUID(),scan,1000,null,null).status(),"free sale needs its own grant (decision 13)");
        var sold=sellProducts(cashier,UUID.randomUUID(),scan,product,1);
        assertEquals(201,sold.status(),sold.json().toString());
        assertEquals("موظف اختبار",sold.text("sellerName"));
        var ownerScan=scanMember(owner.access(),owner,m.code()).text("scanId");
        assertEquals(404,sellProducts(cashier,UUID.randomUUID(),ownerScan,product,1).status(),"a scan belongs to the seller who made it");
        var ownerSold=sellProducts(owner.access(),UUID.randomUUID(),ownerScan,product,1);
        assertEquals(201,ownerSold.status());

        assertEquals(1,call("GET","/api/v1/partner/sales",null,cashier).json().size(),"own sales only");
        assertEquals(2,call("GET","/api/v1/partner/sales",null,owner.access()).json().size());
        assertEquals(403,call("GET","/api/v1/partner/sales/summary",null,cashier).status());
        assertEquals(404,call("GET","/api/v1/partner/sales/"+ownerSold.text("id"),null,cashier).status());
        assertEquals(200,call("GET","/api/v1/partner/sales/"+sold.text("id"),null,cashier).status());

        var stranger=partner();
        assertEquals(404,scanMember(stranger.access(),owner,m.code()).status(),"another partner's store is not found");
        assertEquals(0,call("GET","/api/v1/partner/sales",null,stranger.access()).json().size());
        var member=login(m.phone(),OK_PIN);
        assertEquals(403,call("GET","/api/v1/partner/sales",null,member.access()).status());
    }

    @Test void concurrentSubmitsOfOneInvoiceSellOnce() throws Exception {
        String root=superAccess();var owner=partner();String partnerId=owner.created().text("partnerId");
        var m=claimedMember(root,plan(root,"تزامن "+UUID.randomUUID(),6,true));
        assertEquals(201,walletPost("/api/v1/admin/wallets/"+partnerId+"/topups",root,10000,UUID.randomUUID(),"CASH").status());
        String scan=scanMember(owner.access(),owner,m.code()).text("scanId");
        UUID request=UUID.randomUUID();
        var pool=Executors.newFixedThreadPool(4);
        try {
            var results=new ArrayList<Future<Response>>();
            for(int i=0;i<4;i++)results.add(pool.submit(()->sellFree(owner.access(),request,scan,50000,null,null)));
            var ids=new HashSet<String>();
            for(var f:results){var r=f.get();assertEquals(201,r.status(),r.json().toString());ids.add(r.text("id"));}
            assertEquals(1,ids.size());
        } finally {pool.shutdownNow();}
        assertEquals(9000,walletBalance(partnerId));assertEquals(1000,memberPoints(m.id()));
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM sales WHERE partner_id=?",Integer.class,partnerId));
    }

    // ---- legal documents (V20) ----
    // Versions are immutable and shared by the class database, so expectations are relative to the current one.
    // Only the first test publishes privacy or Kurdish; only the second publishes English terms.
    Response legal(String key,String locale) throws Exception {return call("GET","/api/v1/public/legal-documents/"+key+"?locale="+locale,null,null);}
    Response publishLegal(String access,String key,String locale,String body,int expected) throws Exception {
        return call("PUT","/api/v1/admin/legal-documents/"+key,Map.of("locale",locale,"title","عنوان","body",body,"expectedVersion",expected),access);
    }
    int legalRows(String key,String locale){
        return jdbc.queryForObject("SELECT COUNT(*) FROM legal_document_versions WHERE document_key=? AND locale=?",Integer.class,key,locale);
    }

    @Test void legalDocumentsAreSeededPublicVersionedAndPublishedOnlyWithTheGrant() throws Exception {
        var seeded=legal("privacy","ku");
        assertEquals(200,seeded.status());assertEquals("ar",seeded.text("locale"),"unpublished locale falls back");
        assertTrue(seeded.text("body").startsWith("سياسة الخصوصية\n\n"));
        assertEquals("2026-08-24T00:00:00Z",seeded.text("updatedAt"));
        assertEquals(404,legal("cookies","ar").status());

        String root=superAccess();var person=account(AccountRole.ADMIN);String admin=login(person).access();
        assertEquals(403,call("GET","/api/v1/admin/legal-documents",null,admin).status());
        assertEquals(403,publishLegal(admin,"privacy","ar","نص",1).status());
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("legal.manage")).status());
        assertTrue(call("GET","/api/v1/admin/legal-documents",null,admin).json().size()>=2);

        String body="فقرة أولى\r\n\r\nثانية";
        var published=publishLegal(admin,"privacy","ar",body,1);
        assertEquals(200,published.status(),published.json().toString());
        assertEquals(2,published.json().path("version").asInt());
        assertEquals(person.id().toString(),published.text("publishedBy"));
        var retried=publishLegal(admin,"privacy","ar",body,1);
        assertEquals(200,retried.status());assertEquals(published.json(),retried.json());
        assertEquals(2,legalRows("privacy","ar"));
        var stale=publishLegal(root,"privacy","ar","نص آخر",1);
        assertEquals(409,stale.status());assertEquals("LEGAL_DOCUMENT_VERSION_CONFLICT",stale.text("code"));
        var shown=legal("privacy","ar");
        assertEquals("فقرة أولى\n\nثانية",shown.text("body"));assertEquals(published.text("updatedAt"),shown.text("updatedAt"));

        assertEquals(0,legalRows("privacy","ku"));
        assertEquals(200,publishLegal(admin,"privacy","ku","Deqa kurdî",0).status());
        assertEquals("ku",legal("privacy","ku").text("locale"));
        assertEquals("ar",legal("privacy","en").text("locale"));

        var history=call("GET","/api/v1/admin/legal-documents/privacy/versions",null,admin).json();
        assertEquals(2,history.size());assertEquals(2,history.get(0).path("version").asInt());
        var older=call("GET","/api/v1/admin/legal-documents/privacy/versions?locale=ar&before=2",null,admin).json();
        assertEquals(1,older.size());assertTrue(older.get(0).path("publishedBy").isNull());

        assertThrows(org.springframework.dao.DataAccessException.class,
            ()->jdbc.update("UPDATE legal_document_versions SET body='x' WHERE document_key='privacy'"));
        assertThrows(org.springframework.dao.DataAccessException.class,
            ()->jdbc.update("DELETE FROM legal_document_versions WHERE document_key='privacy'"));
        assertThrows(org.springframework.dao.DataAccessException.class,
            ()->jdbc.execute("TRUNCATE legal_document_versions"));

        assertEquals(204,roleGrants(root,"ADMIN",Set.of()).status());
        assertEquals(403,publishLegal(admin,"privacy","ar",body,2).status(),"revocation affects existing tokens");
    }

    @Test void simultaneousLegalPublicationsKeepOnlyOne() throws Exception {
        String root=superAccess();
        var pool=Executors.newFixedThreadPool(4);
        try {
            var results=new ArrayList<Future<Response>>();
            for(int i=0;i<4;i++){String body="Text "+i;results.add(pool.submit(()->publishLegal(root,"terms","en",body,0)));}
            var statuses=new ArrayList<Integer>();
            for(var f:results)statuses.add(f.get().status());
            Collections.sort(statuses);
            assertEquals(List.of(200,409,409,409),statuses);
        } finally {pool.shutdownNow();}
        assertEquals(1,legalRows("terms","en"));
    }

    // ---- account deletion (V21) ----
    Response askDeletion(String access,String pin) throws Exception {return call("POST","/api/v1/member/account-deletion",Map.of("currentPin",pin),access);}
    Response deletionStep(String access,String id,String step) throws Exception {return call("POST","/api/v1/admin/account-deletions/"+id+"/"+step,null,access);}
    int rows(String sql,Object... args){return jdbc.queryForObject(sql,Integer.class,args);}
    String processingDeletion(String root,SoldMember m) throws Exception {
        var asked=askDeletion(login(m.phone(),OK_PIN).access(),OK_PIN);assertEquals(200,asked.status(),asked.json().toString());
        assertEquals(200,deletionStep(root,asked.text("id"),"processing").status());return asked.text("id");
    }

    @Test void aMemberAsksToBeDeletedAndAdministrationProcessesTheRequest() throws Exception {
        String root=superAccess(),planId=plan(root,"حذف "+UUID.randomUUID(),6,true);
        var m=claimedMember(root,planId);String access=login(m.phone(),OK_PIN).access();
        assertTrue(call("GET","/api/v1/member/account-deletion",null,access).json().path("request").isNull());

        var wrong=askDeletion(access,"000000");
        assertEquals(400,wrong.status());assertEquals("CURRENT_PIN_INCORRECT",wrong.text("code"));
        assertEquals(1,rows("SELECT failed_pin_attempts FROM users WHERE id=?",m.id()),"counted although the call failed");
        assertEquals(1,rows("SELECT COUNT(*) FROM identity_auth_events WHERE account_id=? AND action='PIN_VERIFY_FAILURE'",m.id()));

        var first=askDeletion(access,OK_PIN);
        assertEquals(200,first.status(),first.json().toString());
        assertTrue(first.text("requestRef").matches("DEL-[0-9]{6,}"));assertEquals("PENDING",first.text("status"));
        assertEquals(0,rows("SELECT failed_pin_attempts FROM users WHERE id=?",m.id()));
        assertEquals(first.text("id"),askDeletion(access,OK_PIN).text("id"),"an open request is returned");
        assertThrows(org.springframework.dao.DuplicateKeyException.class,()->jdbc.update(
            "INSERT INTO account_deletion_requests(id,request_ref,member_account_id,status,source,requested_at,updated_at)"
                +" VALUES (?,?,?,'PENDING','APP',LOCALTIMESTAMP,LOCALTIMESTAMP)",
            UUID.randomUUID().toString(),"DEL-X"+m.id().substring(0,8),m.id()),"one open request per account");
        for(int i=0;i<2;i++){
            var cancelled=call("POST","/api/v1/member/account-deletion/cancellation",null,access);
            assertEquals(200,cancelled.status());assertEquals("CANCELLED",cancelled.text("status"));
        }

        TIME.advance(Duration.ofSeconds(1));
        var second=askDeletion(access,OK_PIN);
        assertNotEquals(first.text("id"),second.text("id"));
        assertEquals(second.text("id"),call("GET","/api/v1/member/account-deletion",null,access).json().path("request").path("id").asString());

        var person=account(AccountRole.ADMIN);String admin=login(person).access();
        assertEquals(403,call("GET","/api/v1/admin/account-deletions",null,admin).status());
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("account.deletion.manage")).status());
        var listed=call("GET","/api/v1/admin/account-deletions?status=PENDING&limit=100",null,admin);
        assertEquals(200,listed.status(),listed.json().toString());
        JsonNode row=null;
        for(var r:listed.json())if(second.text("id").equals(r.path("id").asString()))row=r;
        assertNotNull(row);assertEquals(m.phone(),row.path("memberPhone").asString());
        assertEquals(m.id(),row.path("memberId").asString());assertTrue(row.path("memberNumber").asString().startsWith("JVX-"));

        var early=deletionStep(admin,second.text("id"),"completion");
        assertEquals(409,early.status());assertEquals("DELETION_REQUEST_NOT_PROCESSING",early.text("code"));
        for(int i=0;i<2;i++)assertEquals("PROCESSING",deletionStep(admin,second.text("id"),"processing").text("status"));
        var late=call("POST","/api/v1/member/account-deletion/cancellation",null,access);
        assertEquals(409,late.status());assertEquals("DELETION_REQUEST_NOT_CANCELLABLE",late.text("code"));

        for(int i=0;i<2;i++){
            var failed=call("POST","/api/v1/admin/account-deletions/"+second.text("id")+"/failure",
                Map.of("errorCode","IDENTITY_NOT_CONFIRMED"),admin);
            assertEquals(200,failed.status(),failed.json().toString());assertEquals("FAILED",failed.text("status"));
        }
        assertEquals("DELETION_REQUEST_CLOSED",deletionStep(admin,second.text("id"),"completion").text("code"));
        assertEquals("DELETION_REQUEST_CLOSED",deletionStep(admin,first.text("id"),"processing").text("code"));
        assertEquals("DELETION_REQUEST_NOT_FOUND",deletionStep(admin,UUID.randomUUID().toString(),"completion").text("code"));
        TIME.advance(Duration.ofSeconds(1));
        var third=askDeletion(access,OK_PIN);
        assertEquals("PENDING",third.text("status"));assertNotEquals(second.text("id"),third.text("id"));
        assertEquals(204,roleGrants(root,"ADMIN",Set.of()).status());
        assertEquals(403,deletionStep(admin,third.text("id"),"processing").status(),"revocation affects existing tokens");
        assertEquals("ACTIVE",jdbc.queryForObject("SELECT status FROM users WHERE id=?",String.class,m.id()));
    }

    @Test void wrongPinsOnTheDeletionRequestLockTheAccountLikeLogin() throws Exception {
        String root=superAccess();var m=claimedMember(root,plan(root,"قفل الحذف "+UUID.randomUUID(),6,true));
        String access=login(m.phone(),OK_PIN).access();
        Response last=askDeletion(access,"000000");
        for(int i=0;i<10 && last.status()!=423;i++)last=askDeletion(access,"000000");
        assertEquals(423,last.status());assertEquals("ACCOUNT_LOCKED",last.text("code"));
        assertEquals(423,askDeletion(access,OK_PIN).status(),"a locked account cannot proceed");
        assertEquals(423,login(m.phone(),OK_PIN).status(),"the same lock as login");
        assertEquals(0,rows("SELECT COUNT(*) FROM account_deletion_requests WHERE member_account_id=?",m.id()));
        assertEquals(200,session(access).status(),"the signed-in session survives");
    }

    @Test void completionErasesTheIdentityForfeitsPointsAndReleasesThePhone() throws Exception {
        String root=superAccess();var owner=partner();String partnerId=owner.created().text("partnerId");
        String planId=plan(root,"إتمام "+UUID.randomUUID(),6,true);
        var m=claimedMember(root,planId);
        String number=jdbc.queryForObject("SELECT member_number FROM members WHERE account_id=?",String.class,m.id());
        String product=approvedProduct(root,owner,10000,200,10);
        assertEquals(201,walletPost("/api/v1/admin/wallets/"+partnerId+"/topups",root,10000,UUID.randomUUID(),"CASH").status());
        var member=login(m.phone(),OK_PIN);String access=member.access();
        assertEquals(204,birthDate(access,born("1990-05-17")).status());
        assertEquals(200,avatar(access,png(40,40)).status());String picture=avatarKey(m.id());
        assertEquals(204,call("PUT","/api/v1/devices/token",Map.of("token","device-"+m.id(),"platform","ANDROID"),access).status());
        assertEquals(200,call("PUT","/api/v1/notifications/preferences",Map.of("kind","SALE_RECEIPT","muted",true),access).status());
        String qr=call("POST","/api/v1/member/scan-token",null,access).text("token");
        var asked=sellProducts(owner.access(),UUID.randomUUID(),scanMember(owner.access(),owner,m.code()).text("scanId"),product,1);
        var other=sellProducts(owner.access(),UUID.randomUUID(),scanMember(owner.access(),owner,m.code()).text("scanId"),product,1);
        assertEquals(201,cancel(owner.access(),asked.text("id")).status());
        assertEquals(400,memberPoints(m.id()));
        TIME.advance(Duration.ofHours(1));
        String openScan=scanMember(owner.access(),owner,m.code()).text("scanId");
        String id=processingDeletion(root,m);
        var last=login(m.phone(),OK_PIN);access=last.access();
        String reported=inbox(access).path("items").path(0).path("id").asString();
        assertEquals(204,event(access,reported,"OPENED",null).status());

        var done=deletionStep(root,id,"completion");
        assertEquals(200,done.status(),done.json().toString());assertEquals("COMPLETED",done.text("status"));
        assertEquals(TIME.instant(),instantOf(done,"completedAt"));
        for(String field:List.of("memberId","memberNumber","memberName","memberPhone"))
            assertTrue(done.json().path(field).isNull(),field);

        var user=jdbc.queryForMap("SELECT name,phone_e164,status,pin_hash FROM users WHERE id=?",m.id());
        assertEquals("حساب محذوف",user.get("name"));assertNull(user.get("phone_e164"));assertEquals("DELETED",user.get("status"));
        assertTrue(((String)user.get("pin_hash")).startsWith("{deleted}"));
        assertEquals(0,rows("SELECT COUNT(*) FROM identity_sessions WHERE account_id=? AND revoked_at IS NULL",m.id()));
        assertEquals(1,rows("SELECT COUNT(*) FROM members WHERE account_id=? AND birth_date IS NULL AND avatar_key IS NULL"
            +" AND deleted_at IS NOT NULL AND expires_at=deleted_at",m.id()));
        assertEquals(1,rows("SELECT COUNT(*) FROM member_cards WHERE member_account_id=? AND status='SUSPENDED'",m.id()));
        for(String table:List.of("member_scan_tokens WHERE member_account_id","device_tokens WHERE account_id",
                "notifications WHERE account_id","notification_mutes WHERE account_id","user_permissions WHERE user_id",
                "identity_recovery_codes WHERE account_id"))
            assertEquals(0,rows("SELECT COUNT(*) FROM "+table+"=?",m.id()),table);
        assertEquals(0,rows("SELECT COUNT(*) FROM notification_events WHERE notification_id=?",reported));
        assertFalse(Files.exists(IMAGES.resolve(picture)),"the stored picture is gone");
        assertEquals(0,rows("SELECT COUNT(*) FROM pending_object_deletions WHERE object_key=?",picture));
        assertEquals(0,memberPoints(m.id()));
        assertEquals(1,rows("SELECT COUNT(*) FROM points_ledger WHERE member_account_id=? AND kind='ACCOUNT_DELETED'"
            +" AND delta=-400 AND balance_after=0 AND reference_id=?",m.id(),id));
        assertEquals(2,rows("SELECT COUNT(*) FROM points_ledger WHERE member_account_id=? AND kind='SALE'",m.id()),"history is kept");
        assertEquals(2,rows("SELECT COUNT(*) FROM sales WHERE member_account_id=?",m.id()));
        assertEquals(1,rows("SELECT COUNT(*) FROM membership_payments WHERE member_account_id=?",m.id()));
        assertEquals(1,rows("SELECT COUNT(*) FROM membership_events WHERE member_account_id=? AND action='ACCOUNT_DELETED'",m.id()));
        assertEquals(1,rows("SELECT COUNT(*) FROM sale_cancellations WHERE sale_id=? AND status='EXPIRED' AND reason IS NULL"
            +" AND decided_at IS NOT NULL",asked.text("id")));

        // Nothing can sign in, claim, find, renew, reset, scan or sell to the deleted account.
        assertEquals(401,session(access).status());assertEquals(401,refresh(last.refresh()).status());
        assertEquals(401,login(m.phone(),OK_PIN).status());assertEquals(401,login(number,OK_PIN).status());
        assertEquals("CARD_CLAIM_REJECTED",claim(m.code(),m.phone(),OK_PIN).text("code"));
        assertEquals("INVALID_RECOVERY",resetPin(m.phone(),m.recoveryCode(),OK_PIN_6).text("code"));
        assertEquals("MEMBER_SCAN_INVALID",scanMember(owner.access(),owner,m.code()).text("code"));
        assertEquals("MEMBER_SCAN_INVALID",scanMember(owner.access(),owner,qr).text("code"));
        long wallet=walletBalance(partnerId);
        assertEquals("CARD_NOT_ACTIVE",sellFree(owner.access(),UUID.randomUUID(),openScan,1000,null,null).text("code"));
        assertEquals(wallet,walletBalance(partnerId));assertEquals(0,memberPoints(m.id()));
        assertEquals("MEMBER_ACCOUNT_DELETED",cancel(owner.access(),other.text("id")).text("code"));
        String admin="/api/v1/admin/members/"+m.id();
        assertEquals("MEMBER_NOT_FOUND",call("GET",admin,null,root).text("code"));
        assertEquals("MEMBER_NOT_FOUND",call("POST",admin+"/renewals",Map.of("requestId",UUID.randomUUID(),"planId",planId,
            "payment",Map.of("method","CASH")),root).text("code"));
        assertEquals("MEMBER_NOT_FOUND",call("PUT",admin+"/pin",Map.of("pin",OK_PIN_5),root).text("code"));
        assertEquals("MEMBER_NOT_FOUND",call("POST",admin+"/card/suspension",null,root).text("code"));
        for(var found:call("GET","/api/v1/admin/members?query="+number,null,root).json())
            assertNotEquals(m.id(),found.path("id").asString());
        assertEquals(404,call("PUT","/api/v1/admin/users/"+m.id()+"/role",Map.of("roleKey","ADMIN"),root).status());
        var receipt=call("GET","/api/v1/partner/sales/"+other.text("id"),null,owner.access()).json();
        assertEquals("حساب محذوف",receipt.path("member").path("name").asString());
        assertEquals("",receipt.path("member").path("memberNumber").asString());

        // The database itself refuses to revive or change the account.
        for(String change:List.of("status='ACTIVE',phone_e164='+12025550199'","name='x'","role_id=2","failed_pin_attempts=1"))
            assertThrows(org.springframework.dao.DataAccessException.class,
                ()->jdbc.update("UPDATE users SET "+change+" WHERE id=?",m.id()),change);
        assertThrows(org.springframework.dao.DataAccessException.class,
            ()->jdbc.update("UPDATE members SET deleted_at=NULL WHERE account_id=?",m.id()));

        var again=deletionStep(root,id,"completion");
        assertEquals(200,again.status());assertEquals(done.json(),again.json());
        assertEquals(1,rows("SELECT COUNT(*) FROM points_ledger WHERE member_account_id=? AND kind='ACCOUNT_DELETED'",m.id()));

        // The number is free: a new membership with a new card, while the old card stays unusable.
        assertEquals("CARD_NOT_AVAILABLE",sell(root,UUID.randomUUID(),m.phone(),m.code(),planId).text("code"));
        String code=stockCard(root);var resold=sell(root,UUID.randomUUID(),m.phone(),code,planId);
        assertEquals(200,resold.status(),resold.json().toString());assertNotEquals(m.id(),resold.text("memberId"));
        assertEquals(200,claim(code,m.phone(),OK_PIN_2).status());
        var fresh=login(m.phone(),OK_PIN_2);assertEquals(200,fresh.status());
        assertTrue(call("GET","/api/v1/member/account-deletion",null,fresh.access()).json().path("request").isNull());
        assertEquals(0,memberPoints(resold.text("memberId")));
    }

    @Autowired com.jovx.api.mediacleanup.service.ObjectDeletionService objectDeletions;
    @Autowired com.jovx.api.mediacleanup.repository.PendingDeletionRepository pendingDeletions;

    @Test void recordedRemovalsAreRetriedOnceDueAndForgottenWhenTheyWork() throws Exception {
        jdbc.update("DELETE FROM pending_object_deletions");
        String key="avatars/"+UUID.randomUUID()+"/"+UUID.randomUUID()+".jpg";
        Files.createDirectories(IMAGES.resolve(key).getParent());Files.write(IMAGES.resolve(key),new byte[]{1});
        pendingDeletions.failed(key,2,TIME.instant().plusSeconds(60),TIME.instant());
        pendingDeletions.add(key,TIME.instant());
        assertEquals(0,objectDeletions.run(),"not due yet, and recording it again changes nothing");
        assertTrue(Files.exists(IMAGES.resolve(key)));
        TIME.advance(Duration.ofSeconds(61));
        assertEquals(1,objectDeletions.run());
        assertFalse(Files.exists(IMAGES.resolve(key)));
        assertEquals(0,rows("SELECT COUNT(*) FROM pending_object_deletions"));
        // A key the store refuses stays recorded with a later try.
        pendingDeletions.add("outside/the/store",TIME.instant());
        assertEquals(0,objectDeletions.run());
        assertEquals(1,rows("SELECT COUNT(*) FROM pending_object_deletions WHERE attempts=1 AND next_attempt_at>created_at"));
        assertEquals(0,objectDeletions.run(),"waiting for its next try");
        jdbc.update("DELETE FROM pending_object_deletions");
    }

    @Test void aSaleRacingTheCompletionNeverLeavesPointsBehind() throws Exception {
        String root=superAccess();var owner=partner();String partnerId=owner.created().text("partnerId");
        assertEquals(201,walletPost("/api/v1/admin/wallets/"+partnerId+"/topups",root,100000,UUID.randomUUID(),"CASH").status());
        var pool=Executors.newFixedThreadPool(2);
        try {
            for(int round=0;round<5;round++){
                var m=claimedMember(root,plan(root,"سباق الحذف "+UUID.randomUUID(),6,true));
                String scan=scanMember(owner.access(),owner,m.code()).text("scanId"),id=processingDeletion(root,m);
                var barrier=new java.util.concurrent.CyclicBarrier(2);
                var sale=pool.submit(()->{barrier.await(5,TimeUnit.SECONDS);return sellFree(owner.access(),UUID.randomUUID(),scan,50000,null,null);});
                var completion=pool.submit(()->{barrier.await(5,TimeUnit.SECONDS);return deletionStep(root,id,"completion");});
                var sold=sale.get(30,TimeUnit.SECONDS);var done=completion.get(30,TimeUnit.SECONDS);
                assertEquals(200,done.status(),done.json().toString());
                assertTrue(sold.status()==201||"CARD_NOT_ACTIVE".equals(sold.text("code")),sold.json().toString());
                assertEquals(0,memberPoints(m.id()),"a sale that got in first is forfeited with the rest");
                assertEquals(0,rows("SELECT COUNT(*) FROM notifications WHERE account_id=?",m.id()));
            }
        } finally {pool.shutdownNow();}
    }

    @Test void racingCancellationProcessingAndCompletionLeaveOneOutcome() throws Exception {
        String root=superAccess();
        var pool=Executors.newFixedThreadPool(4);
        try {
            var m=claimedMember(root,plan(root,"سباق الإلغاء "+UUID.randomUUID(),6,true));
            String access=login(m.phone(),OK_PIN).access();
            String id=askDeletion(access,OK_PIN).text("id");
            var cancel=pool.submit(()->call("POST","/api/v1/member/account-deletion/cancellation",null,access));
            var processing=pool.submit(()->deletionStep(root,id,"processing"));
            var statuses=List.of(cancel.get(30,TimeUnit.SECONDS).status(),processing.get(30,TimeUnit.SECONDS).status());
            assertEquals(List.of(200,409),statuses.stream().sorted().toList());

            var other=claimedMember(root,plan(root,"إتمام متزامن "+UUID.randomUUID(),6,true));
            String second=processingDeletion(root,other);
            var results=new ArrayList<Future<Response>>();
            for(int i=0;i<4;i++)results.add(pool.submit(()->deletionStep(root,second,"completion")));
            for(var f:results){var r=f.get(30,TimeUnit.SECONDS);assertEquals(200,r.status(),r.json().toString());}
            assertEquals(1,rows("SELECT COUNT(*) FROM identity_auth_events WHERE account_id=? AND action='ACCOUNT_DELETED'",other.id()));
        } finally {pool.shutdownNow();}
    }

    // ---- member recovery code (V23) ----
    /** Weak PINs (owner decision 2026-12-14, see WeakPins): refused wherever a new PIN is set, with nothing written. */
    @Test void aWeakPinIsRefusedWhereverANewPinIsSetAndNothingIsWritten() throws Exception {
        String root=superAccess(),weak=weakPin();
        // A new partner and a new employee: no account row at all.
        String partnerPhone=nextPhone();var body=registration(partnerPhone);body.put("pin",weak);
        var refusedPartner=call("POST","/api/v1/admin/partners",body,root);
        assertEquals(400,refusedPartner.status());assertEquals("PIN_TOO_WEAK",refusedPartner.text("code"));
        assertEquals(0,jdbc.queryForObject("SELECT COUNT(*) FROM users WHERE phone_e164=?",Integer.class,partnerPhone));
        var owner=partner();String employeePhone=nextPhone();
        var weakEmployee=employeeBody(employeePhone,Set.of(owner.created().text("storeId")),Set.of());weakEmployee.put("pin",weak);
        var refusedEmployee=call("POST","/api/v1/partner/employees",weakEmployee,owner.access());
        assertEquals(400,refusedEmployee.status());assertEquals("PIN_TOO_WEAK",refusedEmployee.text("code"));
        assertEquals(0,jdbc.queryForObject("SELECT COUNT(*) FROM users WHERE phone_e164=?",Integer.class,employeePhone));
        // An employee's PIN replaced, a partner's PIN reset by administration: the old PIN keeps working.
        var employee=employee(owner,employeePhone,Set.of());assertEquals(201,employee.status());
        var worker=login(employeePhone,EMPLOYEE_PIN);assertEquals(200,worker.status());
        var employeePin=call("PUT","/api/v1/partner/employees/"+employee.text("userId")+"/pin",Map.of("pin",weak),owner.access());
        assertEquals(400,employeePin.status());assertEquals("PIN_TOO_WEAK",employeePin.text("code"));
        assertEquals(200,session(worker.access()).status(),"no session was ended");
        String ownerAccount=owner.created().text("accountId");
        String ownerPhone=jdbc.queryForObject("SELECT phone_e164 FROM users WHERE id=?",String.class,ownerAccount);
        String ownerHash=jdbc.queryForObject("SELECT pin_hash FROM users WHERE id=?",String.class,ownerAccount);
        var partnerPin=call("PUT",partnerPath(owner)+"/pin",Map.of("pin",weak),root);
        assertEquals(400,partnerPin.status());assertEquals("PIN_TOO_WEAK",partnerPin.text("code"));
        assertEquals(ownerHash,jdbc.queryForObject("SELECT pin_hash FROM users WHERE id=?",String.class,ownerAccount));
        assertEquals(200,login(ownerPhone,OK_PIN).status());

        // A member: own change, recovery code, administration, and the card claim.
        var m=claimedMember(root,plan(root,"رمز ضعيف "+UUID.randomUUID(),6,true));
        var auth=login(m.phone(),OK_PIN);
        var before=jdbc.queryForMap("SELECT pin_hash,pin_changed_at,failed_pin_attempts,locked_until FROM users WHERE id=?",m.id());
        var own=call("PUT","/api/v1/account/pin",Map.of("currentPin",OK_PIN,"newPin",weak),auth.access());
        assertEquals(400,own.status());assertEquals("PIN_TOO_WEAK",own.text("code"));
        var recovered=resetPin(m.phone(),m.recoveryCode(),weak);
        assertEquals(400,recovered.status());assertEquals("PIN_TOO_WEAK",recovered.text("code"));
        assertEquals(0,authEvents(m.id(),"PIN_RECOVERY_FAILURE"),"a weak PIN is validation: no attempt, no audit row");
        var admin=call("PUT","/api/v1/admin/members/"+m.id()+"/pin",Map.of("pin",weak),root);
        assertEquals(400,admin.status());assertEquals("PIN_TOO_WEAK",admin.text("code"));
        assertEquals(before,jdbc.queryForMap("SELECT pin_hash,pin_changed_at,failed_pin_attempts,locked_until FROM users WHERE id=?",m.id()));
        assertEquals(200,session(auth.access()).status(),"no session was ended");
        assertEquals(0,authEvents(m.id(),"PIN_CHANGED"));
        // A weak new PIN is input validation: with a wrong current PIN it is answered the same and costs no attempt.
        var uncounted=call("PUT","/api/v1/account/pin",Map.of("currentPin",OK_PIN_5,"newPin",weak),auth.access());
        assertEquals("PIN_TOO_WEAK",uncounted.text("code"));
        assertEquals(0,jdbc.queryForObject("SELECT failed_pin_attempts FROM users WHERE id=?",Integer.class,m.id()));
        assertEquals(0,authEvents(m.id(),"PIN_CHANGE_FAILURE"));
        // The family: the holder creating an account and replacing its PIN.
        String family=nextPhone();
        var weakFamily=call("POST","/api/v1/member/family-accounts",Map.of("requestId",UUID.randomUUID(),"name","سارة","phone",family,"pin",weak),login(m.phone(),OK_PIN).access());
        assertEquals(400,weakFamily.status());assertEquals("PIN_TOO_WEAK",weakFamily.text("code"));
        assertEquals(0,jdbc.queryForObject("SELECT COUNT(*) FROM users WHERE phone_e164=?",Integer.class,family));
        String holder=login(m.phone(),OK_PIN).access();
        var made=call("POST","/api/v1/member/family-accounts",Map.of("requestId",UUID.randomUUID(),"name","سارة","phone",family,"pin",OK_PIN_2),holder);
        assertEquals(201,made.status(),made.json().toString());
        var familyPin=call("PUT","/api/v1/member/family-accounts/"+made.text("id")+"/pin",Map.of("pin",weak),holder);
        assertEquals(400,familyPin.status());assertEquals("PIN_TOO_WEAK",familyPin.text("code"));
        assertEquals(200,login(family,OK_PIN_2).status());
        var ownFamily=call("PUT","/api/v1/account/pin",Map.of("currentPin",OK_PIN_2,"newPin",weak),login(family,OK_PIN_2).access());
        assertEquals("PIN_TOO_WEAK",ownFamily.text("code"));
        // The first PIN at the card claim: the account stays unclaimed and the same card claims with a normal PIN.
        String phone=nextPhone(),code=stockCard(root);
        var sold=sell(root,UUID.randomUUID(),phone,code,plan(root,"رمز أول "+UUID.randomUUID(),6,true));assertEquals(200,sold.status());
        var weakClaim=claim(code,phone,weak);
        assertEquals(400,weakClaim.status());assertEquals("PIN_TOO_WEAK",weakClaim.text("code"));
        assertEquals("PENDING",jdbc.queryForObject("SELECT status FROM users WHERE id=?",String.class,sold.text("memberId")));
        var unknownCard=claim("JVXC-NO-SUCH-CARD",phone,weak);
        assertEquals("PIN_TOO_WEAK",unknownCard.text("code"),"answered before the card is looked up, for any card");
        assertEquals(200,claim(code,phone,OK_PIN_2).status());
        // A malformed PIN keeps its own answer.
        assertEquals("INVALID_REQUEST",resetPin(m.phone(),m.recoveryCode(),weak.substring(1)).text("code"));
    }
    /** R3: an account that already has a weak PIN keeps signing in and confirming it; it is never forced to change. */
    @Test void anAccountWithAWeakStoredPinStillSignsInAndConfirmsItAndMayKeepIt() throws Exception {
        String root=superAccess();var m=claimedMember(root,plan(root,"رمز قديم "+UUID.randomUUID(),6,true));
        jdbc.update("UPDATE users SET pin_hash=? WHERE id=?",new com.jovx.api.security.internal.accounts.SixDigitPinEncoder().encode(weakPin()),m.id());
        var auth=login(m.phone(),weakPin());assertEquals(200,auth.status());
        assertEquals(200,session(auth.access()).status());
        // The current-PIN confirmation of a sensitive action accepts it: a wrong one is refused, the weak right one is not.
        assertEquals("CURRENT_PIN_INCORRECT",askDeletion(auth.access(),OK_PIN_5).text("code"));
        var asked=askDeletion(auth.access(),weakPin());assertEquals(200,asked.status(),asked.json().toString());
        // Nothing forced a change: it still signs in.
        assertEquals(200,login(m.phone(),weakPin()).status());
    }
    Response resetPin(String username,String code,String newPin) throws Exception {
        return call("POST","/api/v1/auth/pin-reset",Map.of("username",username,"recoveryCode",code,"newPin",newPin),null);
    }
    Response rotateRecovery(String access,String pin) throws Exception {
        return call("POST","/api/v1/member/recovery-code/rotation",Map.of("currentPin",pin),access);
    }
    static final String WRONG_RECOVERY="RC-ZZZZ-ZZZZ-ZZZZ";
    int authEvents(String account,String action){return rows("SELECT COUNT(*) FROM identity_auth_events WHERE account_id=? AND action=?",account,action);}

    @Test void thePrintedCodeResetsThePinEndsEverySessionAndStaysValid() throws Exception {
        String root=superAccess();var m=claimedMember(root,plan(root,"استرداد "+UUID.randomUUID(),6,true));
        assertTrue(m.recoveryCode().matches("RC-[A-Z0-9]{4}-[A-Z0-9]{4}-[A-Z0-9]{4}"));
        String hash=jdbc.queryForObject("SELECT code_hash FROM identity_recovery_codes WHERE account_id=?",String.class,m.id());
        assertTrue(hash.startsWith("{bcrypt}"));assertFalse(hash.contains(m.recoveryCode()));
        assertEquals(1,authEvents(m.id(),"RECOVERY_CODE_REGISTERED"));assertEquals(0,authEvents(m.id(),"RECOVERY_CODE_ISSUED"));
        var signedIn=login(m.phone(),OK_PIN);
        // Locked out of the PIN: the code is the way back in.
        Response last=login(m.phone(),"000000");
        for(int i=0;i<10 && last.status()!=423;i++)last=login(m.phone(),"000000");
        assertEquals(423,last.status());
        String number=jdbc.queryForObject("SELECT member_number FROM members WHERE account_id=?",String.class,m.id());

        var done=resetPin(number,m.recoveryCode().toLowerCase(Locale.ROOT).replace("-"," "),OK_PIN_2);
        assertEquals(200,done.status(),done.json().toString());
        assertEquals(m.recoveryCode(),done.text("recoveryCode"),"the same code, for older app versions");
        assertEquals(hash,jdbc.queryForObject("SELECT code_hash FROM identity_recovery_codes WHERE account_id=?",String.class,m.id()),"not replaced");
        assertEquals(401,session(signedIn.access()).status());assertEquals(401,refresh(signedIn.refresh()).status());
        assertEquals(401,login(m.phone(),OK_PIN).status());assertEquals(200,login(m.phone(),OK_PIN_2).status());
        assertEquals(1,authEvents(m.id(),"PIN_RECOVERY_SUCCESS"));
        assertEquals(200,resetPin(m.phone(),m.recoveryCode(),OK_PIN_6).status(),"the printed code works again");
        assertEquals(200,login(m.phone(),OK_PIN_6).status());assertEquals(2,authEvents(m.id(),"PIN_RECOVERY_SUCCESS"));
        assertEquals(1,rows("SELECT COUNT(*) FROM identity_recovery_codes WHERE account_id=?",m.id()));
    }

    @Test void wrongRecoveryCodesPauseThatSourceButNeverThePinLogin() throws Exception {
        String root=superAccess();var m=claimedMember(root,plan(root,"محاولات "+UUID.randomUUID(),6,true));
        for(int i=0;i<5;i++){
            var r=resetPin(m.phone(),WRONG_RECOVERY,OK_PIN_2);
            assertEquals(400,r.status());assertEquals("INVALID_RECOVERY",r.text("code"));
        }
        assertEquals(5,authEvents(m.id(),"PIN_RECOVERY_FAILURE"),"kept although the calls failed");
        assertEquals("INVALID_RECOVERY",resetPin(m.phone(),m.recoveryCode(),OK_PIN_2).text("code"),"paused");
        assertEquals(1,authEvents(m.id(),"PIN_RECOVERY_LOCKED"));
        assertEquals(0,rows("SELECT failed_pin_attempts FROM users WHERE id=?",m.id()));
        assertEquals(200,login(m.phone(),OK_PIN).status(),"the PIN login is untouched");
        TIME.advance(Duration.ofMinutes(15).plusSeconds(1));
        assertEquals(200,resetPin(m.phone(),m.recoveryCode(),OK_PIN_2).status());
    }

    @Test void rotationIsLimitedPerMember() throws Exception {
        String root=superAccess();var m=claimedMember(root,plan(root,"حد التدوير "+UUID.randomUUID(),6,true));
        String access=login(m.phone(),OK_PIN).access();
        for(int i=0;i<5;i++)assertEquals(200,rotateRecovery(access,OK_PIN).status());
        var limited=rotateRecovery(access,OK_PIN);
        assertEquals(429,limited.status());assertEquals("RATE_LIMITED",limited.text("code"));
        assertTrue(limited.headers().firstValue("Retry-After").isPresent());
        TIME.advance(Duration.ofHours(1).plusSeconds(1));
        assertEquals(200,rotateRecovery(access,OK_PIN).status());
    }

    @Test void everyRefusedRecoveryLooksTheSame() throws Exception {
        String root=superAccess(),planId=plan(root,"رفض "+UUID.randomUUID(),6,true);
        var m=claimedMember(root,planId);var owner=account(AccountRole.PARTNER);
        String unclaimedPhone=nextPhone();
        assertEquals(200,sell(root,UUID.randomUUID(),unclaimedPhone,stockCard(root),planId).status());
        var answers=new ArrayList<Response>();
        answers.add(resetPin(nextPhone(),m.recoveryCode(),OK_PIN_2));
        answers.add(resetPin("JVX-99999999",m.recoveryCode(),OK_PIN_2));
        answers.add(resetPin(owner.phone(),m.recoveryCode(),OK_PIN_2));
        answers.add(resetPin(unclaimedPhone,m.recoveryCode(),OK_PIN_2));
        answers.add(resetPin(m.phone(),"not a code",OK_PIN_2));
        jdbc.update("UPDATE users SET status='SUSPENDED' WHERE id=?",m.id());
        answers.add(resetPin(m.phone(),m.recoveryCode(),OK_PIN_2));
        jdbc.update("UPDATE users SET status='ACTIVE' WHERE id=?",m.id());
        for(var r:answers){assertEquals(400,r.status());assertEquals(answers.getFirst().json(),r.json());}
        assertEquals("INVALID_RECOVERY",answers.getFirst().text("code"));
        assertEquals(200,login(m.phone(),OK_PIN).status(),"nothing changed");
        assertEquals(200,resetPin(m.phone(),m.recoveryCode(),OK_PIN_2).status());
    }

    @Test void membersRotateWithTheirPinAndAnAdministrativeResetRetiresTheCode() throws Exception {
        String root=superAccess();var m=claimedMember(root,plan(root,"تدوير "+UUID.randomUUID(),6,true));
        // As for a member who claimed before recovery codes existed.
        jdbc.update("DELETE FROM identity_recovery_codes WHERE account_id=?",m.id());
        String access=login(m.phone(),OK_PIN).access();
        var wrong=rotateRecovery(access,"000000");
        assertEquals("CURRENT_PIN_INCORRECT",wrong.text("code"));
        assertEquals(1,rows("SELECT failed_pin_attempts FROM users WHERE id=?",m.id()));
        assertEquals(0,rows("SELECT COUNT(*) FROM identity_recovery_codes WHERE account_id=?",m.id()));
        var first=rotateRecovery(access,OK_PIN);assertEquals(200,first.status(),first.json().toString());
        var second=rotateRecovery(access,OK_PIN);assertEquals(200,second.status());
        assertEquals(2,authEvents(m.id(),"RECOVERY_CODE_ROTATED"));
        assertEquals("INVALID_RECOVERY",resetPin(m.phone(),first.text("recoveryCode"),OK_PIN_2).text("code"),"replaced");
        assertEquals(403,rotateRecovery(partner().access(),OK_PIN).status());

        assertEquals(204,call("PUT","/api/v1/admin/members/"+m.id()+"/pin",Map.of("pin",OK_PIN_4),root).status());
        assertEquals(0,rows("SELECT COUNT(*) FROM identity_recovery_codes WHERE account_id=?",m.id()));
        assertEquals(1,authEvents(m.id(),"RECOVERY_CODE_REVOKED"));
        assertEquals("INVALID_RECOVERY",resetPin(m.phone(),second.text("recoveryCode"),OK_PIN_2).text("code"));
        assertEquals(401,rotateRecovery(access,OK_PIN).status(),"the reset ended the session");
        assertEquals(200,rotateRecovery(login(m.phone(),OK_PIN_4).access(),OK_PIN_4).status());
    }

    @Test void oneRecoveryCodeUsedConcurrentlySetsOneOfThePins() throws Exception {
        String root=superAccess();var m=claimedMember(root,plan(root,"تزامن الاسترداد "+UUID.randomUUID(),6,true));
        var pool=Executors.newFixedThreadPool(2);
        try {
            var barrier=new java.util.concurrent.CyclicBarrier(2);
            var results=new ArrayList<Future<Response>>();
            for(String pin:List.of(OK_PIN_2,OK_PIN_6))
                results.add(pool.submit(()->{barrier.await(5,TimeUnit.SECONDS);return resetPin(m.phone(),m.recoveryCode(),pin);}));
            var statuses=new ArrayList<Integer>();
            for(var f:results)statuses.add(f.get(30,TimeUnit.SECONDS).status());
            assertEquals(List.of(200,200),statuses,"the code is not used up, so both resets happen one after the other");
            assertEquals(2,authEvents(m.id(),"PIN_RECOVERY_SUCCESS"));
            assertEquals(1,List.of(OK_PIN_2,OK_PIN_6).stream().filter(pin->{try{return login(m.phone(),pin).status()==200;}catch(Exception e){throw new IllegalStateException(e);}}).count());
        } finally {pool.shutdownNow();}
    }

    // ---- support tickets (V22) ----
    static final String SUPPORT="/api/v1/member/support/tickets",SUPPORT_ADMIN="/api/v1/admin/support/tickets";
    Response openTicket(String access,UUID request,String subject,String body) throws Exception {
        return call("POST",SUPPORT,Map.of("requestId",request,"subject",subject,"body",body),access);
    }
    Response answerTicket(String access,String base,String id,UUID request,String body) throws Exception {
        return call("POST",base+"/"+id+"/messages",Map.of("requestId",request,"body",body),access);
    }
    Response ticketStep(String access,String base,String id,String step) throws Exception {
        return call("POST",base+"/"+id+"/"+step,null,access);
    }

    @Test void aMemberAndSupportHoldAConversationAndTheReplyIsNotified() throws Exception {
        String root=superAccess(),planId=plan(root,"دعم "+UUID.randomUUID(),6,true);
        var m=claimedMember(root,planId);String access=login(m.phone(),OK_PIN).access();
        var otherMember=claimedMember(root,planId);String other=login(otherMember.phone(),OK_PIN).access();

        UUID request=UUID.randomUUID();
        var opened=openTicket(access,request,"  البطاقة  ","سطر أول\r\nسطر ثان");
        assertEquals(201,opened.status(),opened.json().toString());
        String id=opened.json().path("ticket").path("id").asString();
        assertEquals("البطاقة",opened.json().path("ticket").path("subject").asString());
        assertEquals("سطر أول\nسطر ثان",opened.json().path("message").path("body").asString());
        var retried=openTicket(access,request,"البطاقة","سطر أول\nسطر ثان");
        assertEquals(201,retried.status());assertEquals(opened.json(),retried.json());
        assertEquals("REQUEST_ID_REUSED",openTicket(access,request,"عنوان آخر","سطر أول\nسطر ثان").text("code"));
        assertEquals("REQUEST_ID_REUSED",openTicket(other,request,"البطاقة","سطر أول\nسطر ثان").text("code"));
        assertEquals(1,rows("SELECT COUNT(*) FROM support_messages WHERE ticket_id=?",id));

        for(var refused:List.of(call("GET",SUPPORT+"/"+id,null,other),answerTicket(other,SUPPORT,id,UUID.randomUUID(),"x"),
                ticketStep(other,SUPPORT,id,"read"),ticketStep(other,SUPPORT,id,"closure"))){
            assertEquals(404,refused.status());assertEquals("SUPPORT_TICKET_NOT_FOUND",refused.text("code"));
        }
        assertEquals(0,call("GET",SUPPORT,null,other).json().size());

        var person=account(AccountRole.ADMIN);String admin=login(person).access();
        assertEquals(403,call("GET",SUPPORT_ADMIN,null,admin).status());
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("support.manage")).status());
        var queue=call("GET",SUPPORT_ADMIN+"?status=WAITING_SUPPORT&limit=100",null,admin);
        assertEquals(200,queue.status(),queue.json().toString());
        JsonNode row=null;
        for(var r:queue.json())if(id.equals(r.path("id").asString()))row=r;
        assertNotNull(row);assertEquals(1,row.path("unreadCount").asInt());assertEquals(m.id(),row.path("memberId").asString());
        assertEquals(m.phone(),row.path("memberPhone").asString());assertTrue(row.path("memberNumber").asString().startsWith("JVX-"));
        assertTrue(call("GET",SUPPORT_ADMIN+"/"+id,null,admin).json().path("messages").get(0).path("readByAdminAt").isNull(),
            "reading marks nothing");
        assertEquals(204,ticketStep(admin,SUPPORT_ADMIN,id,"read").status());
        assertEquals(1,rows("SELECT COUNT(*) FROM support_messages WHERE ticket_id=? AND read_by_admin_at IS NOT NULL",id));

        TIME.advance(Duration.ofSeconds(1));
        UUID answer=UUID.randomUUID();
        var answered=answerTicket(admin,SUPPORT_ADMIN,id,answer,"الرد السري");
        assertEquals(201,answered.status(),answered.json().toString());
        assertEquals("WAITING_MEMBER",answered.json().path("ticket").path("status").asString());
        assertEquals(answered.json(),answerTicket(admin,SUPPORT_ADMIN,id,answer,"الرد السري").json());
        assertEquals("REQUEST_ID_REUSED",answerTicket(root,SUPPORT_ADMIN,id,answer,"الرد السري").text("code"));
        assertEquals(1,rows("SELECT COUNT(*) FROM notifications WHERE account_id=? AND kind='SUPPORT_REPLY'",m.id()),
            "a retry notifies nobody again");
        var notice=kind(inbox(access),"SUPPORT_REPLY");
        assertEquals(id,notice.path("data").path("ticketId").asString());
        assertFalse(notice.toString().contains("الرد السري"));assertFalse(notice.toString().contains("البطاقة"));
        assertEquals(200,call("PUT","/api/v1/notifications/preferences",Map.of("kind","SUPPORT_REPLY","muted",true),access).status());

        var listed=call("GET",SUPPORT,null,access).json().get(0);
        assertEquals(1,listed.path("unreadCount").asInt());assertEquals("WAITING_MEMBER",listed.path("status").asString());
        var latest=call("GET",SUPPORT+"/"+id+"?limit=1",null,access).json();
        assertTrue(latest.path("hasMore").asBoolean());assertEquals(1,latest.path("messages").size());
        String newest=latest.path("messages").get(0).path("id").asString();
        assertEquals("الرد السري",latest.path("messages").get(0).path("body").asString());
        var older=call("GET",SUPPORT+"/"+id+"?limit=1&before="+newest,null,access).json();
        assertFalse(older.path("hasMore").asBoolean());
        assertEquals("سطر أول\nسطر ثان",older.path("messages").get(0).path("body").asString());
        assertEquals(204,ticketStep(access,SUPPORT,id,"read").status());
        assertEquals(0,call("GET",SUPPORT,null,access).json().get(0).path("unreadCount").asInt());
        String second=answerTicket(admin,SUPPORT_ADMIN,id,UUID.randomUUID(),"رد ثان").json().path("message").path("id").asString();
        assertEquals(201,answerTicket(admin,SUPPORT_ADMIN,id,UUID.randomUUID(),"رد ثالث").status());
        assertEquals(204,ticketStep(access,SUPPORT,id,"read?upToMessageId="+second).status());
        assertEquals(1,call("GET",SUPPORT,null,access).json().get(0).path("unreadCount").asInt(),"later ones stay unread");
        String foreign=openTicket(other,UUID.randomUUID(),"أخرى","نص").json().path("message").path("id").asString();
        assertEquals("INVALID_REQUEST",ticketStep(access,SUPPORT,id,"read?upToMessageId="+foreign).text("code"));
        assertEquals(204,ticketStep(admin,SUPPORT_ADMIN,id,"read?upToMessageId="+newest).status());

        for(int i=0;i<2;i++)assertEquals("CLOSED",ticketStep(access,SUPPORT,id,"closure").text("status"));
        assertEquals("SUPPORT_TICKET_CLOSED",answerTicket(access,SUPPORT,id,UUID.randomUUID(),"x").text("code"));
        assertEquals("SUPPORT_TICKET_CLOSED",answerTicket(admin,SUPPORT_ADMIN,id,UUID.randomUUID(),"x").text("code"));
        assertEquals(201,answerTicket(admin,SUPPORT_ADMIN,id,answer,"الرد السري").status(),"a retry of an accepted reply");
        assertEquals("WAITING_MEMBER",ticketStep(admin,SUPPORT_ADMIN,id,"reopening").text("status"));
        var again=answerTicket(access,SUPPORT,id,UUID.randomUUID(),"شكرا");
        assertEquals("WAITING_SUPPORT",again.json().path("ticket").path("status").asString());
        assertEquals(204,roleGrants(root,"ADMIN",Set.of()).status());
        assertEquals(403,ticketStep(admin,SUPPORT_ADMIN,id,"closure").status(),"revocation affects existing tokens");
        assertThrows(org.springframework.dao.DataAccessException.class,
            ()->jdbc.update("UPDATE support_tickets SET status='CLOSED' WHERE id=?",id),"closed needs a closing time");
    }

    @Test void openTicketsAndMessagesAreLimitedEvenUnderConcurrency() throws Exception {
        String root=superAccess();var m=claimedMember(root,plan(root,"حدود الدعم "+UUID.randomUUID(),6,true));
        String access=login(m.phone(),OK_PIN).access();
        var pool=Executors.newFixedThreadPool(6);
        try {
            var results=new ArrayList<Future<Response>>();
            for(int i=0;i<6;i++){String subject="تذكرة "+i;results.add(pool.submit(()->openTicket(access,UUID.randomUUID(),subject,"نص")));}
            var statuses=new ArrayList<Integer>();
            for(var f:results)statuses.add(f.get(30,TimeUnit.SECONDS).status());
            Collections.sort(statuses);
            assertEquals(List.of(201,201,201,409,409,409),statuses);

            String first=call("GET",SUPPORT,null,access).json().get(0).path("id").asString();
            UUID same=UUID.randomUUID();
            var replies=new ArrayList<Future<Response>>();
            for(int i=0;i<4;i++)replies.add(pool.submit(()->answerTicket(access,SUPPORT,first,same,"مكرر")));
            var ids=new HashSet<String>();
            for(var f:replies){
                var r=f.get(30,TimeUnit.SECONDS);assertEquals(201,r.status(),r.json().toString());
                ids.add(r.json().path("message").path("id").asString());
            }
            assertEquals(1,ids.size());

            assertEquals("CLOSED",ticketStep(access,SUPPORT,first,"closure").text("status"));
            var fourth=openTicket(access,UUID.randomUUID(),"رابعة","نص");
            assertEquals(201,fourth.status());
            var reopened=ticketStep(root,SUPPORT_ADMIN,first,"reopening");
            assertEquals(409,reopened.status());assertEquals("SUPPORT_TICKET_LIMIT_REACHED",reopened.text("code"));

            // Five messages so far in this hour (four openings and one reply): fifteen more are accepted.
            String open=fourth.json().path("ticket").path("id").asString();
            for(int i=0;i<15;i++)assertEquals(201,answerTicket(access,SUPPORT,open,UUID.randomUUID(),"رسالة "+i).status());
            var flood=answerTicket(access,SUPPORT,open,UUID.randomUUID(),"زيادة");
            assertEquals(409,flood.status());assertEquals("SUPPORT_MESSAGE_LIMIT_REACHED",flood.text("code"));
            assertEquals(201,answerTicket(root,SUPPORT_ADMIN,open,UUID.randomUUID(),"رد الدعم").status());
            TIME.advance(Duration.ofHours(1).plusSeconds(1));
            assertEquals(201,answerTicket(access,SUPPORT,open,UUID.randomUUID(),"بعد ساعة").status());
        } finally {pool.shutdownNow();}
    }

    @Test void theMemberAndSupportWritingAtOnceDoNotDeadlock() throws Exception {
        String root=superAccess();var m=claimedMember(root,plan(root,"تزامن الدعم "+UUID.randomUUID(),6,true));
        String access=login(m.phone(),OK_PIN).access();
        String id=openTicket(access,UUID.randomUUID(),"تزامن","نص").json().path("ticket").path("id").asString();
        var pool=Executors.newFixedThreadPool(2);
        try {
            for(int round=0;round<15;round++){
                var barrier=new java.util.concurrent.CyclicBarrier(2);
                var mine=pool.submit(()->{barrier.await(5,TimeUnit.SECONDS);return answerTicket(access,SUPPORT,id,UUID.randomUUID(),"عضو");});
                var theirs=pool.submit(()->{barrier.await(5,TimeUnit.SECONDS);return answerTicket(root,SUPPORT_ADMIN,id,UUID.randomUUID(),"دعم");});
                assertEquals(201,mine.get(30,TimeUnit.SECONDS).status());
                assertEquals(201,theirs.get(30,TimeUnit.SECONDS).status());
            }
        } finally {pool.shutdownNow();}
        assertEquals(31,rows("SELECT COUNT(*) FROM support_messages WHERE ticket_id=?",id));
    }

    @Test void openingATicketWhileTheMembershipIsRenewedDoesNotDeadlock() throws Exception {
        String root=superAccess(),planId=plan(root,"تجديد ودعم "+UUID.randomUUID(),6,true);
        var m=claimedMember(root,planId);String access=login(m.phone(),OK_PIN).access();
        var pool=Executors.newFixedThreadPool(2);
        try {
            for(int round=0;round<15;round++){
                var barrier=new java.util.concurrent.CyclicBarrier(2);
                var opened=pool.submit(()->{barrier.await(5,TimeUnit.SECONDS);return openTicket(access,UUID.randomUUID(),"تذكرة","نص");});
                var renewed=pool.submit(()->{barrier.await(5,TimeUnit.SECONDS);return call("POST","/api/v1/admin/members/"+m.id()+"/renewals",
                    Map.of("requestId",UUID.randomUUID(),"planId",planId,"payment",Map.of("method","CASH")),root);});
                var ticket=opened.get(30,TimeUnit.SECONDS);var renewal=renewed.get(30,TimeUnit.SECONDS);
                assertEquals(201,ticket.status(),ticket.json().toString());
                assertEquals(200,renewal.status(),renewal.json().toString());
                assertEquals(200,ticketStep(access,SUPPORT,ticket.json().path("ticket").path("id").asString(),"closure").status());
            }
        } finally {pool.shutdownNow();}
        assertEquals(16,rows("SELECT COUNT(*) FROM membership_payments WHERE member_account_id=?",m.id()));
    }

    @Test void deletingAnAccountRemovesItsTicketsEvenWhileSupportIsAnswering() throws Exception {
        String root=superAccess(),planId=plan(root,"محو الدعم "+UUID.randomUUID(),6,true);
        var kept=claimedMember(root,planId);
        var person=account(AccountRole.ADMIN);
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("support.manage")).status());
        String agent=login(person).access();
        assertEquals(201,openTicket(login(kept.phone(),OK_PIN).access(),UUID.randomUUID(),"باقية","نص").status());
        var pool=Executors.newFixedThreadPool(2);
        try {
            for(int round=0;round<5;round++){
                var m=claimedMember(root,planId);String access=login(m.phone(),OK_PIN).access();
                String id=openTicket(access,UUID.randomUUID(),"خاص","نص خاص").json().path("ticket").path("id").asString();
                assertEquals(201,answerTicket(root,SUPPORT_ADMIN,id,UUID.randomUUID(),"رد").status());
                String deletion=processingDeletion(root,m);
                var barrier=new java.util.concurrent.CyclicBarrier(2);
                // The session check locks the caller's role row: an ADMIN answers while the SUPER_ADMIN completes,
                // so the two calls meet only on the member's locks.
                var answer=pool.submit(()->{barrier.await(5,TimeUnit.SECONDS);return answerTicket(agent,SUPPORT_ADMIN,id,UUID.randomUUID(),"متزامن");});
                var completion=pool.submit(()->{barrier.await(5,TimeUnit.SECONDS);return deletionStep(root,deletion,"completion");});
                var answered=answer.get(30,TimeUnit.SECONDS);var done=completion.get(30,TimeUnit.SECONDS);
                assertEquals(200,done.status(),done.json().toString());
                assertTrue(answered.status()==201||"SUPPORT_TICKET_NOT_FOUND".equals(answered.text("code")),answered.json().toString());
                assertEquals(0,rows("SELECT COUNT(*) FROM support_tickets WHERE member_account_id=?",m.id()));
                assertEquals(0,rows("SELECT COUNT(*) FROM support_messages WHERE ticket_id=?",id));
                assertEquals(0,rows("SELECT COUNT(*) FROM notifications WHERE account_id=?",m.id()));
                assertEquals("SUPPORT_TICKET_NOT_FOUND",call("GET",SUPPORT_ADMIN+"/"+id,null,root).text("code"));
                assertEquals(401,openTicket(access,UUID.randomUUID(),"بعد الحذف","نص").status());
            }
        } finally {pool.shutdownNow();}
        assertEquals(1,rows("SELECT COUNT(*) FROM support_tickets WHERE member_account_id=?",kept.id()),"others keep theirs");
    }

    // ---- member notification settings and weekly inbox (V26) ----
    static final String WEEKLY="/api/v1/notifications/weekly",PUSH_SETTINGS="/api/v1/notifications/settings";
    static Map<String,Object> pushSettings(boolean savings,boolean support,boolean quiet,String start,String end){
        return Map.of("offers",true,"partners",true,"prizes",true,"store",true,"savings",savings,"orders",true,
            "support",support,"quietHours",Map.of("enabled",quiet,"start",start,"end",end));
    }
    String storedNotice(String account,String kind,Instant created){
        String id=UUID.randomUUID().toString();
        jdbc.update("INSERT INTO notifications(id,account_id,kind,title,body,created_at) VALUES (?,?,?,'t','b',?)",
            id,account,kind,java.sql.Timestamp.from(created));
        return id;
    }
    Map<String,Object> outbox(String account,String kind){
        return jdbc.queryForMap("SELECT o.status,o.attempts,o.last_error,o.next_attempt_at FROM notification_outbox o"
            +" JOIN notifications n ON n.id=o.notification_id WHERE n.account_id=? AND n.kind=?"
            +" ORDER BY n.created_at DESC LIMIT 1",account,kind);
    }
    void assertWaiting(String account,String kind,Instant until){
        var row=outbox(account,kind);
        assertEquals("PENDING",row.get("status"),kind);assertEquals("QUIET_HOURS",row.get("last_error"),kind);
        assertEquals(0,row.get("attempts"),"waiting uses no attempt");
        assertEquals(java.sql.Timestamp.from(until),row.get("next_attempt_at"),kind);
    }
    void assertSkipped(String account,String kind,String reason){
        var row=outbox(account,kind);
        assertEquals("SKIPPED",row.get("status"),kind);assertEquals(reason,row.get("last_error"),kind);
    }

    @Test void theWeeklyInboxPagesByCursorWithoutLosingMicrosecondsAndCountsAllWeeks() throws Exception {
        String root=superAccess();var m=claimedMember(root,plan(root,"أسبوع "+UUID.randomUUID(),6,true));
        String access=login(m.phone(),OK_PIN).access();
        jdbc.update("DELETE FROM notification_outbox WHERE notification_id IN (SELECT id FROM notifications WHERE account_id=?)",m.id());
        jdbc.update("DELETE FROM notifications WHERE account_id=?",m.id());
        var week=com.jovx.api.notifications.model.NotificationModels.Week.of(0,TIME.instant());
        var shared=week.start().plusSeconds(1).plus(1,ChronoUnit.MICROS);
        String first=storedNotice(m.id(),"SALE_RECEIPT",week.start());
        String twinA=storedNotice(m.id(),"SUPPORT_REPLY",shared),twinB=storedNotice(m.id(),"MEMBER_MESSAGE",shared);
        String newest=storedNotice(m.id(),"MEMBERSHIP_RENEWED",shared.plus(1,ChronoUnit.MICROS));
        String older=storedNotice(m.id(),"SUPPORT_REPLY",week.start().minus(1,ChronoUnit.MICROS));
        storedNotice(m.id(),"SALE_RECEIPT",week.end());

        var expected=new ArrayList<String>();expected.add(newest);
        expected.addAll(twinA.compareTo(twinB)>0?List.of(twinA,twinB):List.of(twinB,twinA));expected.add(first);
        var seen=new ArrayList<String>();String cursor="";
        for(int page=0;page<5;page++){
            var r=call("GET",WEEKLY+"?limit=1"+cursor,null,access);assertEquals(200,r.status(),r.json().toString());
            for(var n:r.json().path("items"))seen.add(n.path("id").asString());
            assertEquals(6,r.json().path("unread").path("total").asInt(),"every week counts");
            assertEquals(2,r.json().path("unread").path("support").asInt());
            assertEquals(1,r.json().path("unread").path("jovx").asInt());
            if(!r.json().path("hasMore").asBoolean()){assertTrue(r.json().path("nextBeforeId").isNull());break;}
            cursor="&beforeCreatedAt="+r.text("nextBeforeCreatedAt")+"&beforeId="+r.text("nextBeforeId");
        }
        assertEquals(expected,seen,"newest first, the id breaking ties, nothing skipped or repeated");
        var before=call("GET",WEEKLY+"?weekOffset=1",null,access).json();
        assertEquals(1,before.path("items").size());assertEquals(older,before.path("items").get(0).path("id").asString());
        assertEquals(week.start().toString(),before.path("weekEnd").asString());

        var other=claimedMember(root,plan(root,"أسبوع آخر "+UUID.randomUUID(),6,true));
        var theirs=call("GET",WEEKLY+"?weekOffset=1",null,login(other.phone(),OK_PIN).access()).json();
        assertEquals(0,theirs.path("items").size(),"only the recipient's own");
        assertEquals(200,call("GET",WEEKLY,null,partner().access()).status());
    }
    @Test void switchedOffCategoriesAndQuietHoursHoldOnlyThePush() throws Exception {
        String root=superAccess(),planId=plan(root,"هدوء "+UUID.randomUUID(),6,true);
        var owner=partner();String partnerId=owner.created().text("partnerId");
        var m=claimedMember(root,planId);String access=login(m.phone(),OK_PIN).access();
        assertEquals(403,call("GET",PUSH_SETTINGS,null,owner.access()).status());
        var defaults=call("GET",PUSH_SETTINGS,null,access);assertEquals(200,defaults.status(),defaults.json().toString());
        assertTrue(defaults.json().path("support").asBoolean());
        assertFalse(defaults.json().path("quietHours").path("enabled").asBoolean());
        String product=approvedProduct(root,owner,10000,200,null);
        walletPost("/api/v1/admin/wallets/"+partnerId+"/topups",root,100000,UUID.randomUUID(),"CASH");
        while(dispatcher.dispatchDue()>0){}

        var now=TIME.instant().atZone(ZoneId.of("Asia/Damascus")).toLocalTime().truncatedTo(ChronoUnit.MINUTES);
        String from=now.minusHours(1).toString(),to=now.plusHours(1).toString();
        var until=new com.jovx.api.notifications.model.NotificationModels.QuietHours(true,LocalTime.parse(from),
            LocalTime.parse(to)).endOfWindow(TIME.instant()).orElseThrow();
        for(String broken:List.of(from,now.minusHours(2).toString()))
            assertEquals("INVALID_QUIET_HOURS",call("PUT",PUSH_SETTINGS,pushSettings(true,true,true,from,broken),access).text("code"));
        for(int i=0;i<2;i++){
            var saved=call("PUT",PUSH_SETTINGS,pushSettings(true,false,true,from,to),access);
            assertEquals(200,saved.status(),saved.json().toString());assertEquals(saved.json(),call("GET",PUSH_SETTINGS,null,access).json());
        }
        assertEquals(1,rows("SELECT COUNT(*) FROM notification_push_settings WHERE account_id=?",m.id()));

        String sale=sellProducts(owner.access(),UUID.randomUUID(),scanMember(owner.access(),owner,m.code()).text("scanId"),product,1).text("id");
        assertEquals(201,cancel(owner.access(),sale).status());
        String ticket=openTicket(access,UUID.randomUUID(),"سؤال","نص").json().path("ticket").path("id").asString();
        assertEquals(201,answerTicket(root,SUPPORT_ADMIN,ticket,UUID.randomUUID(),"رد").status());
        while(dispatcher.dispatchDue()>0){}
        assertWaiting(m.id(),"SALE_RECEIPT",TIME.instant().plus(Duration.ofMinutes(15)));
        assertSkipped(m.id(),"SUPPORT_REPLY","CATEGORY_OFF");
        assertSkipped(m.id(),"SALE_CANCEL_REQUESTED","PUSH_NOT_CONFIGURED");
        var box=inbox(access);
        for(String kind:List.of("SALE_RECEIPT","SUPPORT_REPLY","SALE_CANCEL_REQUESTED"))
            assertFalse(kind(box,kind).isMissingNode(),kind+" stays in the inbox");
        var asked=kind(box,"SALE_CANCEL_REQUESTED");
        assertEquals("ACCOUNT",asked.path("category").asString());assertEquals("HIGH",asked.path("priority").asString());
        assertFalse(asked.path("data").path("cancellationId").asString().isEmpty());

        // Switching quiet hours off makes the waiting push due at once.
        assertEquals(200,call("PUT",PUSH_SETTINGS,pushSettings(false,false,false,from,to),access).status());
        while(dispatcher.dispatchDue()>0){}
        assertSkipped(m.id(),"SALE_RECEIPT","CATEGORY_OFF");

        // And a window that is left alone releases the push when it ends.
        assertEquals(200,call("PUT",PUSH_SETTINGS,pushSettings(false,false,true,from,to),access).status());
        // Later than the notice of the membership sale, so the newest one below is the renewal's.
        TIME.advance(Duration.ofSeconds(1));
        assertEquals(200,call("POST","/api/v1/admin/members/"+m.id()+"/renewals",Map.of("requestId",UUID.randomUUID(),"planId",planId,
            "payment",Map.of("method","CASH")),root).status());
        while(dispatcher.dispatchDue()>0){}
        assertWaiting(m.id(),"MEMBERSHIP_RENEWED",TIME.instant().plus(Duration.ofMinutes(15)));
        TIME.instant=until.minusSeconds(1);while(dispatcher.dispatchDue()>0){}
        assertWaiting(m.id(),"MEMBERSHIP_RENEWED",until);
        TIME.instant=until;while(dispatcher.dispatchDue()>0){}
        assertSkipped(m.id(),"MEMBERSHIP_RENEWED","PUSH_NOT_CONFIGURED");
    }
    @Test void readingASupportConversationReadsTheNotificationsOfTheRepliesShown() throws Exception {
        String root=superAccess();var m=claimedMember(root,plan(root,"قراءة "+UUID.randomUUID(),6,true));
        String access=login(m.phone(),OK_PIN).access();
        String ticket=openTicket(access,UUID.randomUUID(),"أولى","نص").json().path("ticket").path("id").asString();
        String second=openTicket(access,UUID.randomUUID(),"ثانية","نص").json().path("ticket").path("id").asString();
        var replies=new ArrayList<String>();
        for(String target:List.of(ticket,ticket,second)){
            TIME.advance(Duration.ofSeconds(1));
            replies.add(answerTicket(root,SUPPORT_ADMIN,target,UUID.randomUUID(),"رد").json().path("message").path("id").asString());
        }
        String unread="SELECT COUNT(*) FROM notifications WHERE account_id=? AND kind='SUPPORT_REPLY' AND read_at IS NULL"
            +" AND data->>'ticketId'=?";
        assertEquals(204,ticketStep(access,SUPPORT,ticket,"read?upToMessageId="+replies.get(0)).status());
        assertEquals(1,rows(unread,m.id(),ticket),"the later reply stays unread");
        assertEquals(1,rows(unread,m.id(),second));
        var summary=call("GET",WEEKLY,null,access).json().path("unread");
        assertEquals(2,summary.path("support").asInt());
        for(int i=0;i<2;i++)assertEquals(204,ticketStep(access,SUPPORT,ticket,"read").status());
        assertEquals(0,rows(unread,m.id(),ticket));assertEquals(1,rows(unread,m.id(),second),"another ticket is untouched");
        assertEquals(1,rows("SELECT COUNT(*) FROM notifications WHERE account_id=? AND kind='MEMBERSHIP_RENEWED' AND read_at IS NULL",m.id()));
    }
    @Test void signingInOnAnotherPhoneStopsThePushesOfTheEarlierOne() throws Exception {
        String root=superAccess(),planId=plan(root,"هاتف "+UUID.randomUUID(),6,true);
        var m=claimedMember(root,planId);var other=claimedMember(root,planId);
        String lost=login(m.phone(),OK_PIN).access(),theirs=login(other.phone(),OK_PIN).access();
        for(String access:List.of(lost,theirs))
            assertEquals(204,call("PUT","/api/v1/devices/token",Map.of("token","device-"+UUID.randomUUID(),"platform","ANDROID"),access).status());
        login(m.phone(),OK_PIN);
        assertEquals(0,rows("SELECT COUNT(*) FROM device_tokens WHERE account_id=?",m.id()));
        assertEquals(1,rows("SELECT COUNT(*) FROM device_tokens WHERE account_id=?",other.id()),"another account's phone is untouched");
        assertEquals(401,call("PUT","/api/v1/devices/token",Map.of("token","device-"+UUID.randomUUID(),"platform","ANDROID"),lost).status(),"the lost phone cannot come back");
    }
    @Autowired com.jovx.api.notifications.repository.NotificationRepository notificationRows;
    /** Whether the inbox holds a notification of this kind about this id (the newest page is enough: it was just raised). */
    boolean told(String access,String kind,String dataKey,String id) throws Exception {
        for(var n:inbox(access).path("items"))
            if(kind.equals(n.path("kind").asString())&&id.equals(n.path("data").path(dataKey).asString()))return true;
        return false;
    }
    @Test void staffWhoHandleAnEventAreToldAboutItAndOtherStaffAreNot() throws Exception {
        String root=superAccess();
        var admin=login(account(AccountRole.ADMIN)).access();
        var m=claimedMember(root,plan(root,"إدارة "+UUID.randomUUID(),6,true));
        String member=login(m.phone(),OK_PIN).access();
        try {
            assertEquals(204,roleGrants(root,"ADMIN",Set.of("support.manage","partner.create")).status());
            assertEquals(204,call("PUT","/api/v1/devices/token",Map.of("token","admin-device-"+UUID.randomUUID(),"platform","ANDROID"),admin).status(),"administration registers a phone");

            // A member writes to support: the staff with support.manage hear about it, the subject only.
            String ticket=openTicket(member,UUID.randomUUID(),"سؤال عن البطاقة","نص خاص بالعضو").json().path("ticket").path("id").asString();
            assertTrue(told(admin,"ADMIN_SUPPORT_MESSAGE","ticketId",ticket));
            assertTrue(told(root,"ADMIN_SUPPORT_MESSAGE","ticketId",ticket),"the super administrator hears about everything");
            var heard=kind(inbox(admin),"ADMIN_SUPPORT_MESSAGE");
            assertEquals("سؤال عن البطاقة",heard.path("body").asString());
            assertFalse(heard.toString().contains("نص خاص بالعضو"),"never the member's own words");
            assertFalse(told(member,"ADMIN_SUPPORT_MESSAGE","ticketId",ticket),"the member is not told");
            assertEquals(204,call("POST","/api/v1/notifications/"+heard.path("id").asString()+"/read",null,admin).status());

            // An administrator registers a partner: the other holder of partner.create hears, the creator does not.
            String pending=create(admin,nextPhone()).text("partnerId");
            assertTrue(told(root,"ADMIN_PARTNER_PENDING","partnerId",pending));
            assertFalse(told(admin,"ADMIN_PARTNER_PENDING","partnerId",pending),"not about its own action");

            // Without the grants the same events pass the administrator by.
            assertEquals(204,roleGrants(root,"ADMIN",Set.of("notification.manage")).status());
            String second=openTicket(member,UUID.randomUUID(),"سؤال ثان","نص").json().path("ticket").path("id").asString();
            assertTrue(told(root,"ADMIN_SUPPORT_MESSAGE","ticketId",second));
            assertFalse(told(admin,"ADMIN_SUPPORT_MESSAGE","ticketId",second),"no support.manage, no notice");
            String third=create(root,nextPhone()).text("partnerId");
            assertFalse(told(admin,"ADMIN_PARTNER_PENDING","partnerId",third),"no partner.create, no notice");
            assertFalse(told(root,"ADMIN_PARTNER_PENDING","partnerId",third),"not about its own action");
        } finally {
            roleGrants(root,"ADMIN",Set.of("notification.manage"));
        }
        String employeePhone=nextPhone();employee(partner(),employeePhone,Set.of("member.scan"));
        assertEquals(403,call("GET","/api/v1/notifications",null,login(employeePhone,EMPLOYEE_PIN).access()).status(),"partner employees still get none");
    }
    @Test void aCancellationRequestIsSentFirstAndAdministrationMessagesLast() throws Exception {
        String root=superAccess();var m=claimedMember(root,plan(root,"ترتيب "+UUID.randomUUID(),6,true));
        while(dispatcher.dispatchDue()>0){}
        // Due in the opposite order of their urgency.
        var kinds=List.of("MEMBER_MESSAGE","SALE_RECEIPT","SALE_CANCEL_REQUESTED");
        for(int i=0;i<kinds.size();i++)
            notificationRows.insert(new com.jovx.api.notifications.model.NotificationModels.Notification(UUID.randomUUID(),UUID.fromString(m.id()),kinds.get(i),
                "t","b",Map.of(),TIME.instant().minusSeconds(60-i),null));
        var order=notificationRows.lockDue(TIME.instant(),100).stream().filter(p->p.accountId().toString().equals(m.id())).map(p->p.kind()).toList();
        assertEquals(List.of("SALE_CANCEL_REQUESTED","SALE_RECEIPT","MEMBER_MESSAGE"),order);
        while(dispatcher.dispatchDue()>0){}
    }
    @Test void devicesKeepVersionAndLocaleAndDeletionRemovesThePushSettings() throws Exception {
        String root=superAccess();var m=claimedMember(root,plan(root,"جهاز "+UUID.randomUUID(),6,true));
        String access=login(m.phone(),OK_PIN).access(),token="device-"+UUID.randomUUID();
        assertEquals(204,call("PUT","/api/v1/devices/token",Map.of("token",token,"platform","ANDROID","appVersion","1.4.0","locale","ar"),access).status());
        assertEquals(1,rows("SELECT COUNT(*) FROM device_tokens WHERE token=? AND app_version='1.4.0' AND locale='ar'",token));
        assertEquals(204,call("PUT","/api/v1/devices/token",Map.of("token",token,"platform","ANDROID"),access).status());
        assertEquals(1,rows("SELECT COUNT(*) FROM device_tokens WHERE token=? AND app_version IS NULL AND locale IS NULL",token));

        assertEquals(200,call("PUT",PUSH_SETTINGS,pushSettings(false,true,true,"22:00","08:00"),access).status());
        for(String broken:List.of("quiet_start='08:00'","quiet_start='15:59'","quiet_end='08:00:30'"))
            assertThrows(org.springframework.dao.DataAccessException.class,
                ()->jdbc.update("UPDATE notification_push_settings SET "+broken+" WHERE account_id=?",m.id()));
        assertEquals(200,deletionStep(root,processingDeletion(root,m),"completion").status());
        assertEquals(0,rows("SELECT COUNT(*) FROM notification_push_settings WHERE account_id=?",m.id()));
        assertEquals(0,rows("SELECT COUNT(*) FROM device_tokens WHERE account_id=?",m.id()));
        assertEquals(401,call("PUT",PUSH_SETTINGS,pushSettings(true,true,false,"22:00","08:00"),access).status());
    }

    // ---- member saved location (V25) ----
    static final String LOCATION="/api/v1/member/location",LOCATION_REPORT="/api/v1/admin/reports/member-locations";
    Response saveLocation(String access,double latitude,double longitude,Instant captured) throws Exception {
        return call("PUT",LOCATION,Map.of("latitude",latitude,"longitude",longitude,"accuracyMeters",12.4,
            "capturedAt",captured.toString(),"consent",true),access);
    }
    int storedAt(String member,String latitude,String longitude){
        return rows("SELECT COUNT(*) FROM member_locations WHERE member_account_id=? AND latitude="+latitude
            +" AND longitude="+longitude,member);
    }

    @Test void onlyTheLatestNewerLocationIsKeptAndNoResponseReturnsIt() throws Exception {
        String root=superAccess(),planId=plan(root,"موقع "+UUID.randomUUID(),6,true);
        var m=claimedMember(root,planId);String access=login(m.phone(),OK_PIN).access();
        assertTrue(call("GET",LOCATION,null,access).json().path("location").isNull());

        var first=saveLocation(access,33.513807,36.276528,TIME.instant());
        assertEquals(200,first.status(),first.json().toString());
        assertEquals(13,first.json().path("location").path("accuracyMeters").asInt());
        assertFalse(first.json().toString().contains("itude"),first.json().toString());
        assertEquals(first.json(),call("GET",LOCATION,null,access).json());
        assertEquals(1,storedAt(m.id(),"33.5138","36.2765"));
        assertEquals(first.json(),saveLocation(access,33.513807,36.276528,TIME.instant()).json(),"a retry");
        assertEquals(first.json(),saveLocation(access,10,10,TIME.instant().minusSeconds(30)).json(),"an older capture");
        assertEquals(1,storedAt(m.id(),"33.5138","36.2765"));

        TIME.advance(Duration.ofSeconds(5));
        assertEquals(200,saveLocation(access,-33.86885,-151.20929,TIME.instant()).status());
        assertEquals(1,rows("SELECT COUNT(*) FROM member_locations WHERE member_account_id=?",m.id()),"no history");
        assertEquals(1,storedAt(m.id(),"-33.8689","-151.2093"));

        // Two changes counted so far: eight more are accepted in this hour.
        for(int i=0;i<8;i++){
            TIME.advance(Duration.ofSeconds(1));
            assertEquals(200,saveLocation(access,33.5,36.3,TIME.instant()).status());
        }
        TIME.advance(Duration.ofSeconds(1));
        var limited=saveLocation(access,34,36,TIME.instant());
        assertEquals(429,limited.status());assertEquals("RATE_LIMITED",limited.text("code"));
        assertTrue(limited.headers().firstValue("Retry-After").isPresent());
        TIME.advance(Duration.ofHours(1));
        assertEquals(200,saveLocation(access,90,180,TIME.instant()).status());
        assertThrows(org.springframework.dao.DataAccessException.class,
            ()->jdbc.update("UPDATE member_locations SET latitude=91 WHERE member_account_id=?",m.id()));

        // Sixty requests of any outcome fill the hour; a removal still works.
        for(int i=0;i<59;i++)assertEquals(200,saveLocation(access,1,1,TIME.instant()).status(),"a replay");
        assertEquals(429,saveLocation(access,1,1,TIME.instant()).status());
        assertEquals(204,call("DELETE",LOCATION,null,access).status());
        assertEquals(0,rows("SELECT COUNT(*) FROM member_locations WHERE member_account_id=?",m.id()));
    }

    @Test void aDelayedSaveCannotUndoARemoval() throws Exception {
        String root=superAccess();var m=claimedMember(root,plan(root,"سحب الموقع "+UUID.randomUUID(),6,true));
        String access=login(m.phone(),OK_PIN).access();
        Instant inFlight=TIME.instant().plusSeconds(90);
        for(int i=0;i<2;i++){
            assertEquals(204,call("DELETE",LOCATION,null,access).status(),"also with nothing stored");
            TIME.advance(Duration.ofSeconds(1));
        }
        assertEquals(1,rows("SELECT COUNT(*) FROM member_location_withdrawals WHERE member_account_id=?",m.id()));
        var late=saveLocation(access,33.5,36.3,inFlight);
        assertEquals(409,late.status(),late.json().toString());
        assertEquals("LOCATION_CAPTURE_BEFORE_WITHDRAWAL",late.text("code"));
        assertEquals(409,saveLocation(access,33.5,36.3,TIME.instant()).status(),"too soon for an accurate clock");
        TIME.advance(Duration.ofMinutes(2));
        assertEquals(200,saveLocation(access,33.5,36.3,TIME.instant()).status());
    }

    @Test void concurrentSavesLeaveTheNewestCapture() throws Exception {
        String root=superAccess();var m=claimedMember(root,plan(root,"تزامن الموقع "+UUID.randomUUID(),6,true));
        String access=login(m.phone(),OK_PIN).access();
        var pool=Executors.newFixedThreadPool(6);
        try {
            var results=new ArrayList<Future<Response>>();
            for(int i=0;i<6;i++){int n=i;results.add(pool.submit(()->saveLocation(access,30+n,36,TIME.instant().minusSeconds(60-n))));}
            for(var f:results)assertEquals(200,f.get(30,TimeUnit.SECONDS).status());
        } finally {pool.shutdownNow();}
        assertEquals(1,storedAt(m.id(),"35","36"));
    }

    @Test void theDailyReportCountsCardHoldersByAreaAndDeletionRemovesTheirData() throws Exception {
        String root=superAccess(),planId=plan(root,"إحصاء الموقع "+UUID.randomUUID(),6,true);
        jdbc.update("DELETE FROM member_locations");jdbc.update("DELETE FROM member_location_reports");
        var saved=new ArrayList<SoldMember>();
        for(int i=0;i<7;i++){
            var m=claimedMember(root,planId);saved.add(m);
            assertEquals(200,saveLocation(login(m.phone(),OK_PIN).access(),-0.05-i*0.001,36.25,TIME.instant()).status());
        }
        assertEquals(204,call("POST","/api/v1/admin/members/"+saved.get(0).id()+"/card/suspension",null,root).status());
        var person=account(AccountRole.ADMIN);String admin=login(person).access();
        assertEquals(403,call("GET",LOCATION_REPORT,null,admin).status());
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("member.location.report")).status());
        var pool=Executors.newFixedThreadPool(4);
        JsonNode report;
        try {
            var firsts=new ArrayList<Future<Response>>();
            for(int i=0;i<4;i++){String who=i%2==0?root:admin;firsts.add(pool.submit(()->call("GET",LOCATION_REPORT,null,who)));}
            var answers=new HashSet<JsonNode>();
            for(var f:firsts){var r=f.get(30,TimeUnit.SECONDS);assertEquals(200,r.status(),r.json().toString());answers.add(r.json());}
            assertEquals(1,answers.size(),"one snapshot for simultaneous first requests");
            report=answers.iterator().next();
        } finally {pool.shutdownNow();}
        assertEquals(1,report.path("cells").size());
        assertEquals(-0.1,report.path("cells").get(0).path("southLatitude").asDouble());
        assertEquals(36.2,report.path("cells").get(0).path("westLongitude").asDouble());
        assertEquals(5,report.path("cells").get(0).path("memberCount").asInt(),"six card holders, rounded down");
        assertEquals(1,rows("SELECT COUNT(*) FROM member_location_reports"));

        // Four remain countable, but today's report does not move.
        jdbc.update("UPDATE users SET status='SUSPENDED' WHERE id=?",saved.get(1).id());
        var leaving=saved.get(2);String access=login(leaving.phone(),OK_PIN).access();
        assertEquals(204,call("DELETE",LOCATION,null,access).status());
        assertEquals(200,deletionStep(root,processingDeletion(root,leaving),"completion").status());
        assertEquals(0,rows("SELECT COUNT(*) FROM member_locations WHERE member_account_id=?",leaving.id()));
        assertEquals(0,rows("SELECT COUNT(*) FROM member_location_withdrawals WHERE member_account_id=?",leaving.id()));
        assertEquals(401,saveLocation(access,1,1,TIME.instant()).status());
        assertEquals(report,call("GET",LOCATION_REPORT,null,root).json());

        TIME.advance(Duration.ofDays(1));
        var next=call("GET",LOCATION_REPORT,null,superAccess());
        assertEquals(200,next.status(),next.json().toString());
        assertEquals(0,next.json().path("cells").size(),"four are too few");
        assertEquals(1,rows("SELECT COUNT(*) FROM member_location_reports"),"only the latest is kept");
        assertEquals(0,rows("SELECT COUNT(*) FROM member_location_report_cells"));
        assertThrows(org.springframework.dao.DataAccessException.class,()->jdbc.update(
            "INSERT INTO member_location_report_cells SELECT report_date,0,0,4 FROM member_location_reports"));
    }

    // ---- offline card codes (owner decisions 2026-11-30; V30) ----
    static final String OFFLINE_DEVICE="/api/v1/member/offline-code/device";
    /** What the phone shows when its own clock reads phoneClock. */
    static String offlineCode(Response device,Instant phoneClock){
        return com.jovx.api.membership.model.OfflineCodes.code(Base64.getUrlDecoder().decode(device.text("secret")),device.text("deviceId"),
            com.jovx.api.membership.model.OfflineCodes.step(phoneClock,Duration.ofSeconds(30)));
    }
    Response enrolPhone(String access,UUID installation) throws Exception {return call("PUT",OFFLINE_DEVICE,Map.of("installationId",installation),access);}
    Response reportPhone(String access,Response device) throws Exception {return call("POST",OFFLINE_DEVICE+"/contact",Map.of("deviceId",device.text("deviceId")),access);}
    long enrolNotices(String access) throws Exception {long n=0;for(var i:inbox(access).path("items"))if("OFFLINE_DEVICE_ENROLLED".equals(i.path("kind").asString()))n++;return n;}
    /** A partner whose owner can sign in again after the clock moved past the 24 hours of an access token. */
    record Shop(String phone,Response created){}
    Shop shop() throws Exception {String admin=superAccess(),phone=nextPhone();var created=create(admin,phone);assertEquals(201,created.status());activate(admin,created);return new Shop(phone,created);}
    Response offlineScan(Shop shop,String code) throws Exception {
        var auth=login(shop.phone(),OK_PIN);assertEquals(200,auth.status());return scanMember(auth.access(),new Partner(auth.access(),shop.created()),code);
    }
    void assertRefused(Response scan,String why){assertEquals(400,scan.status(),why);assertEquals("MEMBER_SCAN_INVALID",scan.text("code"),why);}

    @Test void aPhoneEnrolledOnlineShowsCodesThatEachBuyOnceAroundTheirTimeStep() throws Exception {
        String root=superAccess();var shop=shop();var m=claimedMember(root,plan(root,"دون اتصال "+UUID.randomUUID(),6,true));
        var member=login(m.phone(),OK_PIN);
        var device=enrolPhone(member.access(),UUID.randomUUID());
        assertEquals(200,device.status(),device.json().toString());
        assertTrue(device.text("deviceId").matches("[0-9a-f]{16}"));assertEquals(30,device.json().path("stepSeconds").asInt());
        assertEquals(TIME.instant(),instantOf(device,"serverTime"));assertEquals(TIME.instant().plus(Duration.ofDays(7)),instantOf(device,"expiresAt"));
        String stored=jdbc.queryForObject("SELECT secret_cipher FROM member_offline_devices WHERE account_id=?",String.class,m.id());
        assertFalse(stored.contains(device.text("secret")),"only the sealed secret is stored");
        assertEquals(0,jdbc.queryForObject("SELECT COUNT(*) FROM member_offline_devices WHERE installation_digest LIKE '%-%'",Integer.class));
        assertEquals(1,enrolNotices(member.access()),"the account hears about the phone");
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM membership_events WHERE member_account_id=? AND action='OFFLINE_DEVICE_ENROLLED'",Integer.class,m.id()));

        String code=offlineCode(device,TIME.instant());assertEquals(42,code.length());
        var scan=offlineScan(shop,code);
        assertEquals(201,scan.status(),scan.json().toString());
        assertTrue(scan.json().path("member").path("memberNumber").asString().startsWith("JVX-"));
        assertEquals("QR",jdbc.queryForObject("SELECT method FROM sale_scans WHERE id=?",String.class,scan.text("scanId")));
        assertNull(jdbc.queryForObject("SELECT buyer_account_id FROM sale_scans WHERE id=?",String.class,scan.text("scanId")));
        assertRefused(offlineScan(shop,code),"a code works once");
        assertRefused(offlineScan(shop,offlineCode(device,TIME.instant().minusSeconds(30))),"an earlier step after a later one");
        assertRefused(offlineScan(shop,offlineCode(device,TIME.instant().plusSeconds(60))),"two steps ahead of the server");
        assertRefused(offlineScan(shop,code.substring(0,30)+(code.charAt(30)=='A'?'Q':'A')+code.substring(31)),"a changed code");
        assertRefused(offlineScan(shop,"JX3.AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA"),"an unknown phone");
        assertEquals(201,offlineScan(shop,offlineCode(device,TIME.instant().plusSeconds(30))).status(),"a phone one step ahead");
        TIME.advance(Duration.ofSeconds(60));
        assertEquals(201,offlineScan(shop,offlineCode(device,TIME.instant())).status(),"every later step is a new code");

        // The online code and the printed card keep working beside it.
        assertEquals(201,offlineScan(shop,call("POST","/api/v1/member/scan-token",null,member.access()).text("token")).status());
        assertEquals(201,offlineScan(shop,m.code()).status());

        // Two partners, one code at the same moment: one of them buys.
        TIME.advance(Duration.ofSeconds(30));String raced=offlineCode(device,TIME.instant());var other=shop();
        var auth=login(shop.phone(),OK_PIN);var till=new Partner(auth.access(),shop.created());
        var otherAuth=login(other.phone(),OK_PIN);var otherTill=new Partner(otherAuth.access(),other.created());
        var barrier=new CyclicBarrier(2);
        try(var executor=Executors.newFixedThreadPool(2)){
            var a=executor.submit(()->{barrier.await(5,TimeUnit.SECONDS);return scanMember(till.access(),till,raced);});
            var b=executor.submit(()->{barrier.await(5,TimeUnit.SECONDS);return scanMember(otherTill.access(),otherTill,raced);});
            var statuses=new ArrayList<>(List.of(a.get(20,TimeUnit.SECONDS).status(),b.get(20,TimeUnit.SECONDS).status()));Collections.sort(statuses);
            assertEquals(List.of(201,400),statuses);
        }
    }
    @Test void thePhoneStopsSevenDaysAfterItLastReportedAndNeverPassesTheMembershipEnd() throws Exception {
        String root=superAccess();var shop=shop();String planId=plan(root,"سبعة أيام "+UUID.randomUUID(),6,true);
        var m=claimedMember(root,planId);var member=login(m.phone(),OK_PIN);
        var device=enrolPhone(member.access(),UUID.randomUUID());assertEquals(200,device.status(),device.json().toString());

        TIME.advance(Duration.ofDays(6));
        var report=reportPhone(refresh(member.refresh()).access(),device);
        assertEquals(200,report.status(),report.json().toString());
        assertEquals(TIME.instant(),instantOf(report,"serverTime"));assertEquals(TIME.instant().plus(Duration.ofDays(7)),instantOf(report,"expiresAt"));
        assertTrue(report.json().path("secret").isMissingNode(),"the secret is answered once");

        // The sign-in reached its normal end on day 7; nobody withdrew it, so the phone goes on offline.
        TIME.advance(Duration.ofDays(6));
        assertEquals(201,offlineScan(shop,offlineCode(device,TIME.instant())).status());
        TIME.advance(Duration.ofDays(1).plusSeconds(30));
        assertRefused(offlineScan(shop,offlineCode(device,TIME.instant())),"7 days after the last report, whatever the phone clock says");

        // Back online: a new sign-in and a new enrolment of the same installation, without a second notification.
        UUID installation=UUID.randomUUID();
        var again=login(m.phone(),OK_PIN);
        assertEquals("OFFLINE_DEVICE_NOT_ENROLLED",reportPhone(again.access(),device).text("code"));
        var second=enrolPhone(again.access(),installation);assertEquals(200,second.status());
        long heard=enrolNotices(again.access());
        var third=enrolPhone(again.access(),installation);assertEquals(200,third.status());
        assertEquals(heard,enrolNotices(again.access()),"the same installation again is not news");
        assertRefused(offlineScan(shop,offlineCode(second,TIME.instant())),"the earlier secret of the same phone");
        assertEquals(201,offlineScan(shop,offlineCode(third,TIME.instant())).status());
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM member_offline_devices WHERE account_id=?",Integer.class,m.id()));

        // A term that ends in two days caps the phone, and a renewal needs one report.
        Instant end=TIME.instant().plus(Duration.ofDays(2));
        jdbc.update("UPDATE members SET expires_at=? WHERE account_id=?",java.sql.Timestamp.from(end),m.id());
        var capped=reportPhone(again.access(),third);assertEquals(end,instantOf(capped,"expiresAt"));
        assertEquals(200,call("POST","/api/v1/admin/members/"+m.id()+"/renewals",Map.of("requestId",UUID.randomUUID(),"planId",planId,
            "payment",Map.of("method","CASH")),superAccess()).status());
        TIME.advance(Duration.ofDays(2).plusSeconds(30));
        assertRefused(offlineScan(shop,offlineCode(third,TIME.instant())),"renewed, but the phone has not reported since");
        var online=refresh(again.refresh());
        assertEquals(200,reportPhone(online.access(),third).status());
        assertEquals(201,offlineScan(shop,offlineCode(third,TIME.instant())).status());

        // After the end nothing is enrolled or renewed.
        jdbc.update("UPDATE members SET expires_at=? WHERE account_id=?",java.sql.Timestamp.from(TIME.instant().minusSeconds(1)),m.id());
        assertEquals("MEMBERSHIP_EXPIRED",reportPhone(online.access(),third).text("code"));
        assertEquals("MEMBERSHIP_EXPIRED",enrolPhone(online.access(),installation).text("code"));
        TIME.advance(Duration.ofSeconds(30));
        assertEquals("MEMBERSHIP_EXPIRED",offlineScan(shop,offlineCode(third,TIME.instant())).text("code"),"told like the printed card");
    }
    @Test void signingOutSigningInElsewhereAPinChangeAndACardSuspensionEndThePhone() throws Exception {
        String root=superAccess();var shop=shop();var m=claimedMember(root,plan(root,"إبطال "+UUID.randomUUID(),6,true));
        var member=login(m.phone(),OK_PIN);
        var device=enrolPhone(member.access(),UUID.randomUUID());assertEquals(200,device.status(),device.json().toString());
        assertEquals(201,offlineScan(shop,offlineCode(device,TIME.instant())).status());

        assertEquals(204,call("POST","/api/v1/auth/logout",Map.of("refresh_token",member.refresh()),null).status());
        TIME.advance(Duration.ofSeconds(30));
        assertRefused(offlineScan(shop,offlineCode(device,TIME.instant())),"signed out");

        var second=login(m.phone(),OK_PIN);var phone=enrolPhone(second.access(),UUID.randomUUID());assertEquals(200,phone.status());
        assertEquals(2,enrolNotices(second.access()),"another installation is news");
        var elsewhere=login(m.phone(),OK_PIN);
        assertRefused(offlineScan(shop,offlineCode(phone,TIME.instant())),"a sign-in elsewhere replaced this one");
        assertEquals("OFFLINE_DEVICE_NOT_ENROLLED",reportPhone(elsewhere.access(),phone).text("code"),"another sign-in cannot keep it alive");

        var third=enrolPhone(elsewhere.access(),UUID.randomUUID());assertEquals(200,third.status());
        assertEquals(204,call("PUT","/api/v1/admin/members/"+m.id()+"/pin",Map.of("pin",OK_PIN_9),root).status());
        assertRefused(offlineScan(shop,offlineCode(third,TIME.instant())),"the PIN was reset");

        var fourth=enrolPhone(login(m.phone(),OK_PIN_9).access(),UUID.randomUUID());assertEquals(200,fourth.status());
        assertEquals(201,offlineScan(shop,offlineCode(fourth,TIME.instant())).status());
        assertEquals(204,call("POST","/api/v1/admin/members/"+m.id()+"/card/suspension",null,root).status());
        assertEquals(0,jdbc.queryForObject("SELECT COUNT(*) FROM member_offline_devices WHERE holder_account_id=?",Integer.class,m.id()));
        TIME.advance(Duration.ofSeconds(30));
        assertRefused(offlineScan(shop,offlineCode(fourth,TIME.instant())),"the card is suspended");
        assertEquals("CARD_NOT_ACTIVE",enrolPhone(login(m.phone(),OK_PIN_9).access(),UUID.randomUUID()).text("code"));

        // Ten enrolments in 24 hours for one sign-in.
        var busy=claimedMember(root,plan(root,"حد "+UUID.randomUUID(),6,true));String access=login(busy.phone(),OK_PIN).access();
        for(int i=0;i<10;i++)assertEquals(200,enrolPhone(access,UUID.randomUUID()).status());
        var limited=enrolPhone(access,UUID.randomUUID());
        assertEquals(429,limited.status());assertEquals("RATE_LIMITED",limited.text("code"));assertTrue(limited.headers().firstValue("Retry-After").isPresent());
    }
    @Test void aFamilyAccountBuysOfflineWithItsOwnPhoneUntilItIsRemoved() throws Exception {
        String root=superAccess();var shop=shop();var m=claimedMember(root,plan(root,"عائلة دون اتصال "+UUID.randomUUID(),6,true));
        var holder=login(m.phone(),OK_PIN);String saraPhone=nextPhone();
        var made=call("POST","/api/v1/member/family-accounts",Map.of("requestId",UUID.randomUUID(),"name","سارة","phone",saraPhone,"pin",OK_PIN_2),holder.access());
        assertEquals(201,made.status(),made.json().toString());String saraId=made.text("id");
        var sara=login(saraPhone,OK_PIN_2);assertEquals(200,sara.status(),sara.json().toString());
        assertEquals("FAMILY_MEMBER",sara.json().path("account").path("role").asString());

        var holders=enrolPhone(holder.access(),UUID.randomUUID());assertEquals(200,holders.status(),holders.json().toString());
        var saras=enrolPhone(sara.access(),UUID.randomUUID());assertEquals(200,saras.status(),saras.json().toString());
        assertEquals(2,jdbc.queryForObject("SELECT COUNT(*) FROM member_offline_devices WHERE holder_account_id=?",Integer.class,m.id()),"one phone per account");
        assertEquals(1,enrolNotices(sara.access()),"the family account hears about its own phone");
        assertEquals(200,reportPhone(sara.access(),saras).status());
        assertEquals("OFFLINE_DEVICE_NOT_ENROLLED",reportPhone(sara.access(),holders).text("code"),"never another account's phone");

        var scan=offlineScan(shop,offlineCode(saras,TIME.instant()));
        assertEquals(201,scan.status(),scan.json().toString());
        assertEquals(m.id(),jdbc.queryForObject("SELECT member_account_id FROM sale_scans WHERE id=?",String.class,scan.text("scanId")).strip(),"the sale stays the holder's");
        assertEquals(saraId,jdbc.queryForObject("SELECT buyer_account_id FROM sale_scans WHERE id=?",String.class,scan.text("scanId")).strip(),"and records who bought");
        var own=offlineScan(shop,offlineCode(holders,TIME.instant()));
        assertEquals(201,own.status(),"each phone has its own steps");
        assertNull(jdbc.queryForObject("SELECT buyer_account_id FROM sale_scans WHERE id=?",String.class,own.text("scanId")));

        // The holder resets her PIN: her sign-in is withdrawn, and the phone with it.
        assertEquals(204,call("PUT","/api/v1/member/family-accounts/"+saraId+"/pin",Map.of("pin",OK_PIN_6),holder.access()).status());
        TIME.advance(Duration.ofSeconds(30));
        assertRefused(offlineScan(shop,offlineCode(saras,TIME.instant())),"the family PIN was reset");
        var back=enrolPhone(login(saraPhone,OK_PIN_6).access(),UUID.randomUUID());assertEquals(200,back.status(),back.json().toString());
        assertEquals(201,offlineScan(shop,offlineCode(back,TIME.instant())).status());

        assertEquals(204,call("DELETE","/api/v1/member/family-accounts/"+saraId,null,holder.access()).status());
        assertEquals(0,jdbc.queryForObject("SELECT COUNT(*) FROM member_offline_devices WHERE account_id=?",Integer.class,saraId));
        TIME.advance(Duration.ofSeconds(30));
        assertRefused(offlineScan(shop,offlineCode(back,TIME.instant())),"removed from the household");
        assertEquals(201,offlineScan(shop,offlineCode(holders,TIME.instant())).status(),"the holder's phone is untouched");
    }

    // ---- partner tiers (V31, owner decisions 2026-12-01) ----
    static final ZoneId DAMASCUS=ZoneId.of("Asia/Damascus");
    LocalDate damascusToday(){return LocalDate.ofInstant(TIME.instant(),DAMASCUS);}
    /** Tiers are shared state of the database: every tier test starts and ends with nobody tiered. */
    void clearTiers(){jdbc.update("UPDATE partner_owners SET tier=NULL,tier_until=NULL,tier_since=NULL");}
    Response setTier(String access,Partner owner,String tier,Object expiresOn) throws Exception {
        var body=new LinkedHashMap<String,Object>();body.put("tier",tier);if(expiresOn!=null)body.put("expiresOn",expiresOn.toString());
        return call("PUT","/api/v1/admin/partners/"+owner.created().text("partnerId")+"/tier",body,access);
    }
    List<String> storeIds(Response page){
        var out=new ArrayList<String>();for(var n:page.json().path("items"))out.add(n.path("id").asString());return out;
    }
    @Test void migrationV31AddsTheTierColumnsHistoryTablePermissionAndSaleTier() throws Exception {
        assertEquals(3,jdbc.queryForObject("SELECT COUNT(*) FROM information_schema.columns WHERE table_name='partner_owners' AND column_name IN ('tier','tier_until','tier_since')",Integer.class));
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM information_schema.columns WHERE table_name='sales' AND column_name='partner_tier'",Integer.class));
        assertEquals(8,jdbc.queryForObject("SELECT COUNT(*) FROM information_schema.columns WHERE table_name='partner_tier_changes'",Integer.class),"with old_tier and old_until");
        assertEquals("ADMIN",jdbc.queryForObject("SELECT level FROM permissions WHERE id=45 AND \"key\"='partner.tier.manage'",String.class));
        String id=partner().created().text("partnerId");
        assertThrows(Exception.class,()->jdbc.update("UPDATE partner_owners SET tier='PLATINUM',tier_until=current_date,tier_since=now() WHERE id=?",id),"only gold, silver or bronze");
        assertThrows(Exception.class,()->jdbc.update("UPDATE partner_owners SET tier='GOLD' WHERE id=?",id),"a tier needs its expiry and start");
    }
    @Test void onlyAdministrationWithThePermissionGrantsATierAndTheRulesOnTheDateHold() throws Exception {
        clearTiers();
        String root=superAccess();var owner=partner();var admin=login(account(AccountRole.ADMIN));
        String until=damascusToday().plusDays(30).toString();
        assertEquals(403,setTier(owner.access(),owner,"GOLD",until).status(),"the partner cannot");
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("partner.store.manage")).status());
        assertEquals(403,setTier(admin.access(),owner,"GOLD",until).status(),"another administration permission is not enough");
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("partner.tier.manage")).status());
        assertEquals(401,call("PUT","/api/v1/admin/partners/"+owner.created().text("partnerId")+"/tier",Map.of("tier","GOLD","expiresOn",until),null).status());

        for(var bad:List.of(Map.of("tier","GOLD"),
                Map.of("tier","GOLD","expiresOn",damascusToday().minusDays(1).toString()),
                Map.of("tier","SILVER","expiresOn",damascusToday().plusYears(5).plusDays(1).toString()),
                Map.of("tier","REGULAR","expiresOn",until))){
            var refused=call("PUT","/api/v1/admin/partners/"+owner.created().text("partnerId")+"/tier",bad,admin.access());
            assertEquals(400,refused.status(),bad.toString());assertEquals("INVALID_TIER_EXPIRY",refused.text("code"),bad.toString());
        }
        assertEquals(400,call("PUT","/api/v1/admin/partners/"+owner.created().text("partnerId")+"/tier",Map.of("tier","PLATINUM","expiresOn",until),admin.access()).status());
        assertEquals(404,call("PUT","/api/v1/admin/partners/"+UUID.randomUUID()+"/tier",Map.of("tier","GOLD","expiresOn",until),admin.access()).status());
        assertEquals(0,jdbc.queryForObject("SELECT COUNT(*) FROM partner_tier_changes WHERE partner_id=?",Integer.class,owner.created().text("partnerId")),"refusals write nothing");

        assertEquals(204,setTier(admin.access(),owner,"GOLD",until).status());
        String id=owner.created().text("partnerId");
        assertEquals("GOLD",jdbc.queryForObject("SELECT tier FROM partner_owners WHERE id=?",String.class,id));
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM partner_tier_changes WHERE partner_id=?",Integer.class,id));
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM partner_events WHERE partner_id=? AND action='TIER_CHANGED'",Integer.class,id));
        var detail=call("GET","/api/v1/admin/partners/"+id,null,admin.access());
        assertEquals("GOLD",detail.text("tier"));assertEquals(until,detail.text("tierExpiresOn"));assertEquals(8,detail.json().path("pointsPercent").asInt());
        var workspace=call("GET","/api/v1/partner/workspace",null,owner.access());
        assertEquals("GOLD",workspace.text("tier"));assertEquals(8,workspace.json().path("pointsPercent").asInt());

        var since=jdbc.queryForObject("SELECT tier_since FROM partner_owners WHERE id=?",java.sql.Timestamp.class,id);
        TIME.advance(Duration.ofMinutes(5));
        assertEquals(204,setTier(admin.access(),owner,"GOLD",damascusToday().plusDays(60)).status());
        assertEquals(since,jdbc.queryForObject("SELECT tier_since FROM partner_owners WHERE id=?",java.sql.Timestamp.class,id),"extending keeps the start");
        // The test clock is fixed: move it between changes so ORDER BY created_at gives the order they were made in.
        TIME.advance(Duration.ofMinutes(1));
        assertEquals(204,setTier(admin.access(),owner,"SILVER",until).status());
        assertTrue(jdbc.queryForObject("SELECT tier_since FROM partner_owners WHERE id=?",java.sql.Timestamp.class,id).after(since),"another tier starts again");

        TIME.advance(Duration.ofMinutes(1));
        assertEquals(204,setTier(admin.access(),owner,"REGULAR",null).status());
        assertNull(jdbc.queryForObject("SELECT tier FROM partner_owners WHERE id=?",String.class,id));
        assertEquals(4,jdbc.queryForObject("SELECT COUNT(*) FROM partner_tier_changes WHERE partner_id=?",Integer.class,id));
        var history=jdbc.queryForList("SELECT tier,old_tier FROM partner_tier_changes WHERE partner_id=? ORDER BY created_at,id",id);
        assertEquals(List.of("GOLD","GOLD","SILVER"),history.stream().limit(3).map(r->r.get("tier")).toList());
        assertEquals(Arrays.asList(null,"GOLD","GOLD","SILVER"),history.stream().map(r->r.get("old_tier")).toList(),"each row keeps what was in force before");
        assertNull(history.get(3).get("tier"),"the last row records regular");
        assertEquals(204,setTier(root,owner,"REGULAR",null).status(),"already regular: nothing to do");
        assertEquals(4,jdbc.queryForObject("SELECT COUNT(*) FROM partner_tier_changes WHERE partner_id=?",Integer.class,id),"a no-op writes no history");
        assertEquals("REGULAR",call("GET","/api/v1/admin/partners/"+id,null,root).text("tier"));
        clearTiers();
    }
    @Test void aTerminatedPartnerCannotBeGivenATier() throws Exception {
        clearTiers();
        String root=superAccess();var owner=partner();String id=owner.created().text("partnerId");
        assertEquals(204,call("POST","/api/v1/admin/partners/"+id+"/termination",Map.of("reason","إغلاق نهائي"),root).status());
        var refused=setTier(root,owner,"GOLD",damascusToday().plusDays(5));
        assertEquals(409,refused.status());assertEquals("PARTNER_TERMINATED",refused.text("code"));
    }
    @Test void thePublicListPutsGoldSilverBronzeFirstAndTheHomeSectionHasOneCardPerPartner() throws Exception {
        clearTiers();
        String root=superAccess();var gold=partner();var silver=partner();var regular=partner();
        String until=damascusToday().plusDays(30).toString();
        assertEquals(204,setTier(root,gold,"GOLD",until).status());
        assertEquals(204,setTier(root,silver,"SILVER",until).status());
        String goldStore=gold.created().text("storeId"),silverStore=silver.created().text("storeId");
        var second=call("POST","/api/v1/partner/stores",storeBody("فرع ذهبي ثان"),gold.access());assertEquals(201,second.status(),second.json().toString());

        var featured=call("GET","/api/v1/public/stores?tier=FEATURED",null,null);
        assertEquals(200,featured.status(),featured.json().toString());
        assertEquals(3,featured.json().path("total").asLong(),"two gold stores and one silver");
        var ids=storeIds(featured);
        assertEquals(silverStore,ids.get(2),"silver after gold");assertTrue(ids.contains(goldStore));
        assertEquals("GOLD",featured.json().path("items").get(0).path("tier").asString());
        assertEquals(8,featured.json().path("items").get(0).path("pointsPercent").asInt());

        var all=call("GET","/api/v1/public/stores?limit=50",null,null);
        assertEquals(ids,storeIds(all).subList(0,3),"the default order starts with the featured stores");
        assertFalse(ids.contains(regular.created().text("storeId")),"a regular partner is not featured");
        assertEquals(storeIds(all),storeIds(call("GET","/api/v1/public/stores?limit=50",null,null)),"the same order all day");

        var home=call("GET","/api/v1/public/home/featured-partners",null,null);
        assertEquals(200,home.status(),home.json().toString());
        assertEquals(1,home.json().path("items").size(),"gold partners only, one card each: the silver partner is left out");
        assertEquals(2,home.json().path("items").get(0).path("storeCount").asInt());assertEquals("GOLD",home.json().path("items").get(0).path("tier").asString());
        assertEquals(1,call("GET","/api/v1/public/home/featured-partners?limit=6",null,null).json().path("items").size(),"older apps may still ask for six");
        assertEquals(gold.created().text("partnerId"),home.json().path("items").get(0).path("partnerId").asString());
        assertEquals(400,call("GET","/api/v1/public/home/featured-partners?limit=7",null,null).status());
        assertEquals(400,call("GET","/api/v1/public/stores?sort=NEAREST",null,null).status());

        // The RANDOM sort: one stable order per seed (paging cuts it), no tier priority needed, a seed is required.
        var shuffled=call("GET","/api/v1/public/stores?sort=RANDOM&seed=3&limit=50",null,null);
        assertEquals(200,shuffled.status(),shuffled.json().toString());
        assertEquals(storeIds(shuffled),storeIds(call("GET","/api/v1/public/stores?sort=RANDOM&seed=3&limit=50",null,null)),"the same seed, the same order");
        assertEquals(storeIds(shuffled).subList(1,2),storeIds(call("GET","/api/v1/public/stores?sort=RANDOM&seed=3&limit=1&offset=1",null,null)));
        for(String bad:List.of("sort=RANDOM","sort=RANDOM&seed=-1","sort=RANDOM&seed=2147483648","sort=RANDOM&seed=x","seed=2147483648")){
            var refused=call("GET","/api/v1/public/stores?"+bad,null,null);
            assertEquals(400,refused.status(),bad);assertEquals("INVALID_QUERY",refused.text("code"),bad);
        }

        var byName=call("GET","/api/v1/public/stores?sort=NAME&limit=50",null,null);
        assertEquals(200,byName.status());
        assertEquals(storeIds(byName).size(),storeIds(byName).stream().distinct().count(),"no store twice");
        clearTiers();
    }
    @Test void aTierEndsAtDamascusMidnightWithoutAnyWrite() throws Exception {
        clearTiers();
        String root=superAccess();var owner=partner();String id=owner.created().text("partnerId");
        LocalDate last=damascusToday().plusDays(1);
        assertEquals(204,setTier(root,owner,"GOLD",last).status());
        long changes=jdbc.queryForObject("SELECT COUNT(*) FROM partner_tier_changes",Long.class);
        String list="/api/v1/public/stores?tier=GOLD&limit=50";
        assertEquals(1,call("GET",list,null,null).json().path("total").asLong());

        Instant midnight=last.plusDays(1).atStartOfDay(DAMASCUS).toInstant();
        TIME.instant=midnight.minusSeconds(1);
        assertEquals(1,call("GET",list,null,null).json().path("total").asLong(),"the last second of the last day");
        TIME.instant=midnight;
        assertEquals(0,call("GET",list,null,null).json().path("total").asLong(),"regular from midnight");
        assertEquals(0,call("GET","/api/v1/public/home/featured-partners",null,null).json().path("items").size());
        assertEquals("GOLD",jdbc.queryForObject("SELECT tier FROM partner_owners WHERE id=?",String.class,id),"nothing was rewritten");
        assertEquals(changes,jdbc.queryForObject("SELECT COUNT(*) FROM partner_tier_changes",Long.class));
        TIME.instant=START;clearTiers();
    }
    @Test void aGoldPartnersSaleCreditsEightPercentAndTheWalletPaysTheSameAndTheTierIsKept() throws Exception {
        clearTiers();
        String root=superAccess();var owner=partner();String partnerId=owner.created().text("partnerId");
        var m=claimedMember(root,plan(root,"ذهبي "+UUID.randomUUID(),6,true));
        String product=approvedProduct(root,owner,10000,200,5);
        walletPost("/api/v1/admin/wallets/"+partnerId+"/topups",root,100000,UUID.randomUUID(),"CASH");
        assertEquals(204,setTier(root,owner,"GOLD",damascusToday().plusDays(30)).status());

        var sale=sellProducts(owner.access(),UUID.randomUUID(),scanMember(owner.access(),owner,m.code()).text("scanId"),product,2);
        assertEquals(201,sale.status(),sale.json().toString());String saleId=sale.text("id");
        assertEquals(1600,memberPoints(m.id()),"8% of 20,000, not the 400 the partner set");
        assertEquals(100000-1600,walletBalance(partnerId),"the wallet pays what the member earns");
        assertEquals(800,jdbc.queryForObject("SELECT unit_points FROM sale_lines WHERE sale_id=?",Long.class,saleId));
        assertEquals("GOLD",jdbc.queryForObject("SELECT partner_tier FROM sales WHERE id=?",String.class,saleId));
        assertEquals(200,jdbc.queryForObject("SELECT points FROM products WHERE id=?",Long.class,product),"the stored product points are never rewritten");
        var shown=call("GET","/api/v1/public/stores/"+owner.created().text("storeId")+"/products",null,null);
        assertEquals(800,shown.json().get(0).path("points").asLong(),"members see the effective points");
        var mine=call("GET","/api/v1/partner/stores/"+owner.created().text("storeId")+"/products",null,owner.access());
        assertEquals(200,mine.json().get(0).path("points").asLong());assertEquals(800,mine.json().get(0).path("memberPoints").asLong());

        long walletBefore=walletBalance(partnerId),pointsBefore=memberPoints(m.id());
        var low=sellFree(owner.access(),UUID.randomUUID(),scanMember(owner.access(),owner,m.code()).text("scanId"),50000,null,3999);
        assertEquals(400,low.status());assertEquals("POINTS_BELOW_MINIMUM",low.text("code"));
        assertEquals(walletBefore,walletBalance(partnerId));assertEquals(pointsBefore,memberPoints(m.id()));
        var free=sellFree(owner.access(),UUID.randomUUID(),scanMember(owner.access(),owner,m.code()).text("scanId"),50000,null,null);
        assertEquals(201,free.status(),free.json().toString());
        assertEquals(pointsBefore+4000,memberPoints(m.id()),"null means the tier minimum");assertEquals(walletBefore-4000,walletBalance(partnerId));
        assertEquals("GOLD",jdbc.queryForObject("SELECT partner_tier FROM sales WHERE id=?",String.class,free.text("id")));
        var typed=sellFree(owner.access(),UUID.randomUUID(),scanMember(owner.access(),owner,m.code()).text("scanId"),50000,null,5000);
        assertEquals(201,typed.status());assertEquals(pointsBefore+4000+5000,memberPoints(m.id()),"a higher typed value is kept");

        var context=call("GET","/api/v1/partner/sales/context",null,owner.access());
        assertEquals("GOLD",context.text("tier"));assertEquals(8,context.json().path("pointsPercent").asInt());

        clearTiers();
    }
    @Test void aRegularPartnerKeepsTwoPercentAndNoTierOnItsSales() throws Exception {
        clearTiers();
        String root=superAccess();var owner=partner();String partnerId=owner.created().text("partnerId");
        var m=claimedMember(root,plan(root,"عادي "+UUID.randomUUID(),6,true));
        walletPost("/api/v1/admin/wallets/"+partnerId+"/topups",root,100000,UUID.randomUUID(),"CASH");
        var free=sellFree(owner.access(),UUID.randomUUID(),scanMember(owner.access(),owner,m.code()).text("scanId"),50000,null,null);
        assertEquals(201,free.status(),free.json().toString());
        assertEquals(1000,memberPoints(m.id()));assertEquals(100000-1000,walletBalance(partnerId));
        assertNull(jdbc.queryForObject("SELECT partner_tier FROM sales WHERE id=?",String.class,free.text("id")));
        assertEquals("REGULAR",call("GET","/api/v1/partner/sales/context",null,owner.access()).text("tier"));
    }
    @Test void oneStoreIsTheListItemForAStoreTheListShowsAndNotFoundForAnyOtherOne() throws Exception {
        clearTiers();
        String root=superAccess();var shown=partner();var suspendedStore=partner();var suspendedPartner=partner();
        var pending=create(root,nextPhone());assertEquals(201,pending.status());
        var withPhone=storeBody("متجر واتساب "+System.nanoTime());withPhone.put("contactPhone","0944 123 456");
        var made=call("POST","/api/v1/partner/stores",withPhone,shown.access());assertEquals(201,made.status(),made.json().toString());
        String id=shown.created().text("storeId"),phoned=made.text("storeId");
        // Every partner here opens a store of one name; past 50 of them the list page may leave this one out.
        assertEquals(1,jdbc.update("UPDATE partner_stores SET name=? WHERE id=?","متجر القائمة "+System.nanoTime(),id));

        for(String store:List.of(id,phoned)){
            String name=jdbc.queryForObject("SELECT name FROM partner_stores WHERE id=?",String.class,store);
            JsonNode listed=null;
            for(var item:call("GET","/api/v1/public/stores?limit=50&sort=NAME&q="+enc(name),null,null).json().path("items"))
                if(item.path("id").asString().equals(store))listed=item;
            assertNotNull(listed,"the list shows "+store);
            var one=call("GET","/api/v1/public/stores/"+store,null,null);
            assertEquals(200,one.status(),one.json().toString());
            assertEquals(listed,one.json(),"the same item as the list");
            assertTrue(one.json().path("distanceMeters").isNull());
        }
        var phonedItem=call("GET","/api/v1/public/stores/"+phoned,null,null).json();
        assertEquals("0944 123 456",phonedItem.path("contactPhone").asString(),"contactPhone is what was stored");
        assertTrue(phonedItem.path("whatsappPhone").isNull(),"the store's phone never feeds whatsappPhone: the partner has no number");
        assertTrue(call("GET","/api/v1/public/stores/"+id,null,null).json().path("whatsappPhone").isNull());
        assertEquals(200,call("GET","/api/v1/public/stores/"+phoned+"?lat=33.5&lng=36.3",null,null).status());
        assertEquals(400,call("GET","/api/v1/public/stores/"+phoned+"?lat=33.5",null,null).status());

        var unknown=call("GET","/api/v1/public/stores/"+UUID.randomUUID(),null,null);
        assertEquals(404,unknown.status());assertEquals("STORE_NOT_FOUND",unknown.text("code"));
        var notActive=call("GET","/api/v1/public/stores/"+pending.text("storeId"),null,null);
        assertEquals(404,notActive.status(),"a store of a partner still pending is not listed");assertEquals("STORE_NOT_FOUND",notActive.text("code"));
        String own=suspendedStore.created().text("storeId");
        assertEquals(200,call("GET","/api/v1/public/stores/"+own,null,null).status());
        assertEquals(204,call("PUT","/api/v1/partner/stores/"+own+"/status",Map.of("status","SUSPENDED"),suspendedStore.access()).status());
        assertEquals(404,call("GET","/api/v1/public/stores/"+own,null,null).status(),"a suspended store is not listed");
        String ofPartner=suspendedPartner.created().text("storeId");
        assertEquals(200,call("GET","/api/v1/public/stores/"+ofPartner,null,null).status());
        assertEquals(204,call("PUT",partnerPath(suspendedPartner)+"/status",Map.of("status","SUSPENDED","reason","مخالفة"),root).status());
        assertEquals(404,call("GET","/api/v1/public/stores/"+ofPartner,null,null).status(),"a store of a suspended partner is not listed");
    }
    @Test void migrationV41AddsTheNullablePartnerContactPhoneWithoutCopyingAnyStorePhone() throws Exception {
        assertEquals(1,rows("SELECT COUNT(*) FROM information_schema.columns WHERE table_name='partner_owners' AND column_name='contact_phone' AND is_nullable='YES' AND character_maximum_length=16"));
        assertEquals(1,rows("SELECT COUNT(*) FROM information_schema.table_constraints WHERE table_name='partner_owners' AND constraint_name='partner_owners_chk_contact_phone'"));
        // A partner whose first store has a phone still starts with none of its own: nothing is copied.
        String root=superAccess(),phone=nextPhone();var body=registration(phone);body.put("contactPhone","011 222 3333");
        var created=call("POST","/api/v1/admin/partners",body,root);assertEquals(201,created.status(),created.json().toString());
        String partnerId=created.text("partnerId");
        assertNull(jdbc.queryForObject("SELECT contact_phone FROM partner_owners WHERE id=?",String.class,partnerId));
        assertEquals("011 222 3333",jdbc.queryForObject("SELECT contact_phone FROM partner_stores WHERE partner_id=?",String.class,partnerId));
        // The column holds E.164 or nothing.
        jdbc.update("UPDATE partner_owners SET contact_phone='+963944123456' WHERE id=?",partnerId);
        jdbc.update("UPDATE partner_owners SET contact_phone=NULL WHERE id=?",partnerId);
        for(String bad:List.of("0944123456","963944123456","+0944123456","+963 944 123 456","abc","+","+1234567890123456"))
            assertThrows(Exception.class,()->jdbc.update("UPDATE partner_owners SET contact_phone=? WHERE id=?",bad,partnerId),bad);
    }
    @Test void administrationAndThePartnerSetThePartnerContactPhoneAndTheDirectoryAndHomeShowIt() throws Exception {
        clearTiers();
        String root=superAccess(),admin=login(account(AccountRole.ADMIN)).access(),loginPhone=nextPhone();
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("partner.create")).status());
        // Registration with a number typed the Syrian way, next to the first store's own phone.
        var body=registration(loginPhone);body.put("contactPhone","011 222 3333");body.put("partnerContactPhone","0944 123 456");
        var created=call("POST","/api/v1/admin/partners",body,admin);assertEquals(201,created.status(),created.json().toString());
        activate(admin,created);
        var owner=new Partner(login(loginPhone,OK_PIN).access(),created);
        String partnerId=created.text("partnerId"),storeId=created.text("storeId"),path=partnerPath(owner);
        assertEquals("+963944123456",jdbc.queryForObject("SELECT contact_phone FROM partner_owners WHERE id=?",String.class,partnerId));
        var badRegistration=registration(nextPhone());badRegistration.put("partnerContactPhone","call me");
        var refused=call("POST","/api/v1/admin/partners",badRegistration,admin);
        assertEquals(400,refused.status());assertEquals("INVALID_PHONE_NUMBER",refused.text("code"));
        assertEquals(0,rows("SELECT COUNT(*) FROM users WHERE phone_e164=?",badRegistration.get("phone")),"a bad number creates no account");

        // Administration reads it in the list and the detail.
        assertEquals("+963944123456",call("GET",path,null,admin).text("partnerContactPhone"));
        boolean listed=false;
        for(var item:call("GET","/api/v1/admin/partners?q="+loginPhone.substring(1),null,admin).json())
            if(item.path("partnerId").asString().equals(partnerId)){listed=true;assertEquals("+963944123456",item.path("partnerContactPhone").asString());}
        assertTrue(listed);
        assertEquals("+963944123456",call("GET","/api/v1/partner/profile",null,owner.access()).text("partnerContactPhone"));

        // The public item and the Home card carry it as whatsappPhone; the store's phone and the login phone stay out of it.
        var item=call("GET","/api/v1/public/stores/"+storeId,null,null);assertEquals(200,item.status());
        assertEquals("+963944123456",item.text("whatsappPhone"));assertEquals("011 222 3333",item.text("contactPhone"));
        assertFalse(item.json().toString().contains(loginPhone),"the login phone is never public");
        assertFalse(item.json().has("phone"));assertFalse(item.json().has("accountId"));
        assertEquals(item.json().path("whatsappPhone"),listedItem(storeId).path("whatsappPhone"),"the list agrees with the one-store read");

        // Administration changes and clears it.
        var changed=call("PUT",path+"/contact-phone",Map.of("partnerContactPhone","+20 100 123 4567"),admin);
        assertEquals(200,changed.status(),changed.json().toString());assertEquals("+201001234567",changed.text("partnerContactPhone"));
        assertEquals("+201001234567",call("GET","/api/v1/public/stores/"+storeId,null,null).text("whatsappPhone"));
        var badWrite=call("PUT",path+"/contact-phone",Map.of("partnerContactPhone","nope"),admin);
        assertEquals(400,badWrite.status());assertEquals("INVALID_PHONE_NUMBER",badWrite.text("code"));
        assertEquals("+201001234567",jdbc.queryForObject("SELECT contact_phone FROM partner_owners WHERE id=?",String.class,partnerId));
        assertEquals(404,call("PUT","/api/v1/admin/partners/"+UUID.randomUUID()+"/contact-phone",Map.of("partnerContactPhone","0944123456"),admin).status());

        // The partner reads and sets its own number; it cannot name another partner.
        assertEquals("+201001234567",call("GET","/api/v1/partner/contact-phone",null,owner.access()).text("partnerContactPhone"));
        var own=call("PUT","/api/v1/partner/contact-phone",Map.of("partnerContactPhone","00963 955 000 111"),owner.access());
        assertEquals(200,own.status(),own.json().toString());assertEquals("+963955000111",own.text("partnerContactPhone"));
        var other=partner();String otherPartner=other.created().text("partnerId");
        assertEquals("+963955000111",call("GET","/api/v1/public/stores/"+storeId,null,null).text("whatsappPhone"));
        assertNull(jdbc.queryForObject("SELECT contact_phone FROM partner_owners WHERE id=?",String.class,otherPartner),"another partner's number is untouched");
        assertEquals(403,call("PUT","/api/v1/partner/contact-phone",Map.of("partnerContactPhone","0944123456"),admin).status(),"administration uses its own route");
        assertEquals(403,call("PUT","/api/v1/admin/partners/"+partnerId+"/contact-phone",Map.of("partnerContactPhone","0944123456"),owner.access()).status(),"a partner cannot use the administration route");
        assertEquals(403,call("PUT","/api/v1/admin/partners/"+otherPartner+"/contact-phone",Map.of("partnerContactPhone","0944123456"),owner.access()).status(),"nor for another partner");
        assertEquals(401,call("GET","/api/v1/partner/contact-phone",null,null).status());

        // An employee of the partner has no route to it.
        String employeePhone=nextPhone();var employee=employee(owner,employeePhone,Set.of());assertEquals(201,employee.status(),employee.json().toString());
        String employeeAccess=login(employeePhone,EMPLOYEE_PIN).access();
        assertEquals(403,call("GET","/api/v1/partner/contact-phone",null,employeeAccess).status());
        assertEquals(403,call("PUT","/api/v1/partner/contact-phone",Map.of("partnerContactPhone","0944123456"),employeeAccess).status());

        // Clearing is allowed: no number, no WhatsApp.
        var cleared=call("PUT","/api/v1/partner/contact-phone",Map.of("partnerContactPhone","  "),owner.access());
        assertEquals(200,cleared.status());assertTrue(cleared.json().path("partnerContactPhone").isNull());
        assertTrue(call("GET","/api/v1/public/stores/"+storeId,null,null).json().path("whatsappPhone").isNull());
        assertNull(jdbc.queryForObject("SELECT contact_phone FROM partner_owners WHERE id=?",String.class,partnerId));

        // A gold partner's Home card carries the number too.
        assertEquals(200,call("PUT","/api/v1/partner/contact-phone",Map.of("partnerContactPhone","0944123456"),owner.access()).status());
        assertEquals(204,setTier(root,owner,"GOLD",damascusToday().plusDays(30)).status());
        boolean card=false;
        for(var c:call("GET","/api/v1/public/home/featured-partners?limit=3",null,null).json().path("items"))
            if(c.path("partnerId").asString().equals(partnerId)){card=true;assertEquals("+963944123456",c.path("whatsappPhone").asString());assertFalse(c.has("phone"));}
        assertTrue(card,"the gold partner is on the Home section");
        assertTrue(rows("SELECT COUNT(*) FROM partner_events WHERE partner_id=? AND action='CONTACT_PHONE_CHANGED'",partnerId)>=4,"every change is audited");
    }
    /** Every journey adds stores to the same database, so the one looked for may be on any page. */
    JsonNode listedItem(String storeId) throws Exception {
        String name=jdbc.queryForObject("SELECT name FROM partner_stores WHERE id=?",String.class,storeId);
        for(int offset=0;;offset+=50){
            var items=call("GET","/api/v1/public/stores?limit=50&offset="+offset+"&sort=NAME&q="+enc(name),null,null).json().path("items");
            for(var item:items)if(item.path("id").asString().equals(storeId))return item;
            if(items.isEmpty())return fail("the list shows "+storeId);
        }
    }
    @Test void searchingAProductNameFindsItsStoresOrderedByTierWithArabicNormalization() throws Exception {
        clearTiers();
        String root=superAccess();var gold=partner();var regular=partner();
        String token=String.valueOf(System.nanoTime());
        named(root,regular,"إفطار "+token,10000,200,null,true);
        named(root,gold,"إفطار "+token+" مميز",10000,200,null,true);
        assertEquals(204,setTier(root,gold,"GOLD",damascusToday().plusDays(30)).status());

        var found=call("GET","/api/v1/public/stores?limit=50&q="+enc("افطار "+token),null,null);
        assertEquals(200,found.status(),found.json().toString());
        assertEquals(List.of(gold.created().text("storeId"),regular.created().text("storeId")),storeIds(found),"gold first; hamza-insensitive");
        assertEquals(0,call("GET","/api/v1/public/stores?q="+enc("افطار "+token+"99"),null,null).json().path("total").asLong());
        for(String wild:List.of("%","_","\\","%25"))
            assertEquals(0,call("GET","/api/v1/public/stores?q="+enc(wild),null,null).json().path("total").asLong(),"a wildcard typed by a guest is text, not a pattern: "+wild);
        long everything=call("GET","/api/v1/public/stores?limit=1",null,null).json().path("total").asLong();
        assertEquals(everything,call("GET","/api/v1/public/stores?limit=1&q="+enc("\u0640\u0640"),null,null).json().path("total").asLong(),"only tatweel filters nothing");
        assertEquals(400,call("GET","/api/v1/public/stores?q=%00",null,null).status(),"a control character is a bad query, not a server error");
        var byName=call("GET","/api/v1/public/stores?sort=NAME&limit=50&q="+enc("افطار "+token),null,null);
        assertEquals(2,byName.json().path("total").asLong(),"an explicit sort keeps no tier priority");
        var products=call("GET","/api/v1/public/products?sort=POINTS_DESC&q="+enc("افطار "+token),null,null);
        assertEquals("GOLD",jdbc.queryForObject("SELECT tier FROM partner_owners WHERE id=?",String.class,gold.created().text("partnerId")));
        assertEquals(800,products.json().path("items").get(0).path("points").asLong(),"POINTS_DESC follows the effective points");
        assertEquals(200,products.json().path("items").get(1).path("points").asLong());
        clearTiers();
    }
    @Test void theRecommendedOrderShowsTodaysGoldPartnerFirstSharesTheFirstPageAndPagesWithoutRepeating() throws Exception {
        clearTiers();
        String root=superAccess();var gold=partner();var regular=partner();
        String token=String.valueOf(System.nanoTime());
        String goldStore=gold.created().text("storeId"),regularStore=regular.created().text("storeId");
        for(int i=1;i<=2;i++)named(root,regular,"عادي "+i+" "+token,10000,200,null,true);
        for(int i=1;i<=5;i++)named(root,gold,"ذهبي "+i+" "+token,10000,200,null,true);
        named(root,gold,"نافد "+token,10000,200,0,true);
        named(root,gold,"معلّق "+token,10000,200,null,false);
        assertEquals(204,setTier(root,gold,"GOLD",damascusToday().plusDays(30)).status());
        assertEquals(gold.created().text("partnerId"),call("GET","/api/v1/public/home/featured-partners",null,null).json().path("items").get(0).path("partnerId").asString(),"the only gold partner has today's Home card");

        String base="/api/v1/public/products?sort=RECOMMENDED&q="+enc(token);
        var all=call("GET",base+"&limit=50",null,null);
        assertEquals(200,all.status(),all.json().toString());
        assertEquals(7,all.json().path("total").asLong(),"guests see every visible product in stock; the pending and the sold out stay hidden");
        var stores=new ArrayList<String>();for(var n:all.json().path("items"))stores.add(n.path("storeId").asString());
        assertEquals(List.of(goldStore,goldStore,goldStore,goldStore,regularStore,regularStore,goldStore),stores,
            "four of the gold partner, then the regular partner's share, then the rest");
        assertEquals(800,all.json().path("items").get(0).path("points").asLong(),"the gold tier's points, as in every other order");

        var paged=new ArrayList<String>();
        for(int from=0;from<7;from+=3){
            var page=call("GET",base+"&limit=3&offset="+from,null,null);
            assertEquals(7,page.json().path("total").asLong());assertEquals(from,page.json().path("offset").asInt());
            paged.addAll(names(page));
        }
        assertEquals(names(all),paged,"pages of three follow one another: nothing twice, nothing skipped");
        assertEquals(names(all),names(call("GET",base+"&limit=50",null,null)),"the same order all day");
        assertEquals(0,call("GET",base+"&offset=7",null,null).json().path("items").size(),"past the end: an empty page");
        assertEquals(7,call("GET",base+"&offset=7",null,null).json().path("total").asLong());

        assertEquals(List.of(regularStore,regularStore),storesOf(call("GET",base+"&storeId="+regularStore,null,null)),"the filters still apply");
        assertEquals(7,call("GET",base+"&inStock=true",null,null).json().path("total").asLong(),"the inStock filter changes nothing now");
        assertEquals(400,call("GET","/api/v1/public/products?sort=BEST",null,null).status(),"an unknown order is still a bad query");

        clearTiers();
        var plain=storesOf(call("GET",base+"&limit=50",null,null));
        assertEquals(7,plain.size());
        assertEquals(5,plain.stream().filter(goldStore::equals).count(),"without a tier the partner keeps its products, only the priority goes");
    }
    @Test void theRandomOrderDrawsFourProductsPerTierThenShufflesTheRestByTheSeed() throws Exception {
        clearTiers();
        String root=superAccess();var gold=partner();var silver=partner();var regular=partner();
        String token=String.valueOf(System.nanoTime());
        String goldStore=gold.created().text("storeId"),silverStore=silver.created().text("storeId"),regularStore=regular.created().text("storeId");
        var soldOut=new HashSet<String>();
        for(int i=1;i<=3;i++)named(root,gold,"ذهبي "+i+" "+token,10000,200,null,true);
        soldOut.add(named(root,gold,"ذهبي نافد "+token,10000,200,0,true));
        for(int i=1;i<=2;i++)named(root,silver,"فضي "+i+" "+token,10000,200,null,true);
        for(int i=1;i<=4;i++)named(root,regular,"عادي "+i+" "+token,10000,200,null,true);
        soldOut.add(named(root,regular,"عادي نافد "+token,10000,200,0,true));
        named(root,gold,"معلّق "+token,10000,200,null,false);
        assertEquals(204,setTier(root,gold,"GOLD",damascusToday().plusDays(30)).status());
        assertEquals(204,setTier(root,silver,"SILVER",damascusToday().plusDays(30)).status());

        String search="/api/v1/public/products?q="+enc(token),base=search+"&sort=RANDOM&seed=";
        var all=call("GET",base+"7&limit=50",null,null);
        assertEquals(200,all.status(),all.json().toString());
        assertEquals(9,all.json().path("total").asLong(),"the pending and the sold out products stay hidden");
        assertEquals(List.of(goldStore,goldStore,goldStore,silverStore,silverStore,regularStore,regularStore,regularStore,regularStore),storesOf(all),
            "up to four of the gold partner, then of the silver one, then of the regular one: every tier has fewer than five here");
        assertTrue(Collections.disjoint(soldOut,ids(all)),"out of stock is not shown");
        assertEquals(9,new HashSet<>(ids(all)).size(),"nothing twice");

        assertEquals(ids(all),ids(call("GET",base+"7&limit=50",null,null)),"the same seed, the same list");
        var paged=new ArrayList<String>();
        for(int from=0;from<9;from+=4)paged.addAll(ids(call("GET",base+"7&limit=4&offset="+from,null,null)));
        assertEquals(ids(all),paged,"pages of one seed follow one another");
        var orders=new HashSet<List<String>>();
        for(int seed=1;seed<=12;seed++){
            var again=call("GET",base+seed+"&limit=50",null,null);
            assertEquals(storesOf(all),storesOf(again),"the tier blocks stay in tier order whatever the seed");
            orders.add(ids(again));
        }
        assertTrue(orders.size()>1,"another seed gives another list");

        for(String bad:List.of("&sort=RANDOM","&sort=RANDOM&seed=-1","&sort=RANDOM&seed=2147483648","&sort=RANDOM&seed=abc")){
            var refused=call("GET",search+bad,null,null);
            assertEquals(400,refused.status(),bad);assertEquals("INVALID_QUERY",refused.text("code"),bad);
        }
        clearTiers();
    }
    @Test void aCategoryShowsOneSectionPerPartnerWithSixProductsAndNeverASoldOutOne() throws Exception {
        clearTiers();
        // A category no other test uses: the database is shared by the whole class.
        String category="7f0b1c1e-0021-4a00-8000-000000000021";
        assertEquals(0,rows("SELECT COUNT(*) FROM products WHERE category_id=?",category),"the category is this test's own");
        String root=superAccess();var gold=partner();var regular=partner();
        String goldStore=gold.created().text("storeId"),regularStore=regular.created().text("storeId");
        for(int i=1;i<=7;i++)inCategory(root,gold,category,"ذهبي "+i,null,true);
        String goldSoldOut=inCategory(root,gold,category,"ذهبي نافد",0,true);
        inCategory(root,gold,category,"معلّق",null,false);
        String elsewhere=named(root,gold,"فئة أخرى",10000,200,null,true);
        String regularSoldOut=inCategory(root,regular,category,"عادي نافد",0,true),regularOne=inCategory(root,regular,category,"عادي",null,true);
        assertEquals(204,setTier(root,gold,"GOLD",damascusToday().plusDays(30)).status());

        String open="/api/v1/public/products/by-partner?categoryId=";
        var all=call("GET",open+category,null,null);
        assertEquals(200,all.status(),all.json().toString());
        assertEquals(2,all.json().path("total").asLong());assertTrue(all.json().path("nextOffset").isNull());
        assertEquals(List.of(gold.created().text("partnerId"),regular.created().text("partnerId")),sectionPartners(all),"the gold partner first");
        var first=all.json().path("sections").get(0);var second=all.json().path("sections").get(1);
        assertEquals("GOLD",first.path("tier").asString());assertEquals("REGULAR",second.path("tier").asString());
        assertFalse(first.path("partnerName").asString().isBlank());
        assertEquals(7,first.path("productCount").asInt(),"every visible product of the category in stock; not the pending or the sold out one");
        assertEquals(1,first.path("storeIds").size());assertEquals(goldStore,first.path("storeIds").get(0).asString());
        assertEquals(6,first.path("products").size());
        for(var product:first.path("products")){
            assertFalse(product.path("outOfStock").asBoolean(),"six in stock leave no place for the sold out one");
            assertNotEquals(goldSoldOut,product.path("id").asString());assertNotEquals(elsewhere,product.path("id").asString());
            assertEquals(category,product.path("categoryId").asString());
        }
        assertEquals(1,second.path("productCount").asInt());assertEquals(regularStore,second.path("storeIds").get(0).asString());
        assertEquals(regularOne,second.path("products").get(0).path("id").asString());
        assertEquals(1,second.path("products").size(),"the sold out product is not shown");
        assertEquals(all.json(),call("GET",open+category,null,null).json(),"the same all day");

        var one=call("GET",open+category+"&limit=1",null,null);
        assertEquals(2,one.json().path("total").asLong());assertEquals(1,one.json().path("nextOffset").asInt());
        var two=call("GET",open+category+"&limit=1&offset=1",null,null);
        assertTrue(two.json().path("nextOffset").isNull());
        assertEquals(sectionPartners(all),List.of(sectionPartners(one).getFirst(),sectionPartners(two).getFirst()),"pages count sections");

        String member=login(claimedMember(root,plan(root,"أقسام "+UUID.randomUUID(),6,true)).phone(),OK_PIN).access();
        String mine="/api/v1/member/products/by-partner?categoryId="+category;
        assertEquals(401,call("GET",mine,null,null).status());assertEquals(403,call("GET",mine,null,gold.access()).status());
        assertTrue(call("PUT","/api/v1/member/products/"+regularOne+"/favourite",null,member).status()<300);
        var marked=call("GET",mine,null,member);
        assertEquals(200,marked.status(),marked.json().toString());assertEquals(sectionPartners(all),sectionPartners(marked));
        assertTrue(marked.json().path("sections").get(1).path("products").get(0).path("favourite").asBoolean());

        assertEquals(0,call("GET",open+UUID.randomUUID(),null,null).json().path("total").asLong(),"an unknown category has no sections");
        for(String bad:List.of("&limit=0","&limit=21","&offset=-1")){
            var refused=call("GET",open+category+bad,null,null);
            assertEquals(400,refused.status(),bad);assertEquals("INVALID_QUERY",refused.text("code"),bad);
        }
        assertEquals(204,call("PUT","/api/v1/partner/stores/"+goldStore+"/status",Map.of("status","SUSPENDED"),gold.access()).status());
        assertEquals(List.of(regular.created().text("partnerId")),sectionPartners(call("GET",open+category,null,null)),"a suspended store's partner has no section");
        clearTiers();
    }
    String inCategory(String root,Partner owner,String category,String name,Integer stock,boolean approve) throws Exception {
        var body=productBody(10000,null,200,stock!=null,stock);body.put("name",name);body.put("categoryId",category);
        var created=createProduct(owner,UUID.randomUUID(),body);assertEquals(201,created.status(),created.json().toString());
        if(approve)assertEquals("APPROVED",call("POST","/api/v1/admin/catalog/products/"+created.text("id")+"/approve",null,root).text("reviewStatus"));
        return created.text("id");
    }
    List<String> ids(Response page){
        var out=new ArrayList<String>();for(var n:page.json().path("items"))out.add(n.path("id").asString());return out;
    }
    List<String> sectionPartners(Response page){
        var out=new ArrayList<String>();for(var n:page.json().path("sections"))out.add(n.path("partnerId").asString());return out;
    }
    List<String> storesOf(Response page){
        var out=new ArrayList<String>();for(var n:page.json().path("items"))out.add(n.path("storeId").asString());return out;
    }

    // ---- partner ratings (V33, owner decisions 2026-12-04) ----
    static final String CLEANLINESS="278853f2-d981-4407-8fe3-bee33f32f364",BAD_SERVICE="244e4bdd-9c28-43ee-97c9-14dc6a7652e1";
    Response rate(String access,String partnerId,Object stars,String reasonId) throws Exception {
        var body=new LinkedHashMap<String,Object>();body.put("stars",stars);body.put("reasonId",reasonId);
        return call("PUT","/api/v1/member/partners/"+partnerId+"/rating",body,access);
    }
    Response publicRatings(String partnerId,String query) throws Exception {return call("GET","/api/v1/public/partners/"+partnerId+"/ratings"+query,null,null);}
    int rated(String partnerId){return rows("SELECT COUNT(*) FROM notifications n JOIN partner_owners p ON p.account_id=n.account_id WHERE p.id=? AND n.kind='PARTNER_RATED'",partnerId);}

    @Test void migrationV33AddsTheRatingTablesReasonsPermissionAndNotificationKind() throws Exception {
        assertEquals("ADMIN",jdbc.queryForObject("SELECT level FROM permissions WHERE id=46 AND \"key\"='partner.rating.manage'",String.class));
        assertEquals("PARTNER",jdbc.queryForObject("SELECT audience FROM notification_event_settings WHERE kind='PARTNER_RATED'",String.class));
        assertEquals(List.of("سوء الخدمة","لم يُطبَّق الخصم","الأسعار مرتفعة","جودة المنتج","النظافة","طول الانتظار","أخرى"),
            jdbc.queryForList("SELECT label FROM partner_rating_reasons WHERE id IN ('244e4bdd-9c28-43ee-97c9-14dc6a7652e1','0df7cf41-3f7f-41a9-92a2-9a5c7d55a17e','d96385be-b958-46db-9e86-d06c58724ee8','609b878b-3acd-41f1-a99f-d9e2793dd264','278853f2-d981-4407-8fe3-bee33f32f364','a720e375-8fd7-4433-b490-160d8c5c01c2','2b75d349-0740-4367-8693-af5601a0272f') ORDER BY sort_order,id",String.class));
        String partnerId=partner().created().text("partnerId");
        var m=account(AccountRole.MEMBER);
        String insert="INSERT INTO partner_ratings(id,partner_id,account_id,stars,reason_id,status,created_at,updated_at) VALUES (?,?,?,?,?,'VISIBLE',now(),now())";
        assertThrows(Exception.class,()->jdbc.update(insert,UUID.randomUUID().toString(),partnerId,m.id().toString(),6,null),"stars 1 to 5");
        assertThrows(Exception.class,()->jdbc.update(insert,UUID.randomUUID().toString(),partnerId,m.id().toString(),3,null),"3 stars need a reason");
        jdbc.update(insert,UUID.randomUUID().toString(),partnerId,m.id().toString(),5,null);
        assertThrows(Exception.class,()->jdbc.update(insert,UUID.randomUUID().toString(),partnerId,m.id().toString(),4,null),"one per account and partner");
        assertThrows(Exception.class,()->jdbc.update("UPDATE partner_ratings SET status='HIDDEN' WHERE account_id=?",m.id().toString()),"hiding needs reason, actor and time");
        jdbc.update("DELETE FROM partner_ratings WHERE account_id=?",m.id().toString());
    }
    @Test void membersAndFamilyAccountsRateAPartnerThePublicSeesItAndTheOwnerHearsOfNewStars() throws Exception {
        String root=superAccess();var owner=partner();String partnerId=owner.created().text("partnerId");
        var m=claimedMember(root,plan(root,"تقييم "+UUID.randomUUID(),6,true));var holder=login(m.phone(),OK_PIN);
        String saraPhone=nextPhone();
        var made=call("POST","/api/v1/member/family-accounts",Map.of("requestId",UUID.randomUUID(),"name","سارة","phone",saraPhone,"pin",OK_PIN_2),holder.access());
        assertEquals(201,made.status(),made.json().toString());String sara=login(saraPhone,OK_PIN_2).access();

        assertEquals("RATING_NOT_FOUND",call("GET","/api/v1/member/partners/"+partnerId+"/rating",null,holder.access()).text("code"));
        assertEquals("REASON_REQUIRED",rate(holder.access(),partnerId,2,null).text("code"));
        assertEquals("INVALID_STARS",rate(holder.access(),partnerId,0,BAD_SERVICE).text("code"));
        assertEquals("UNKNOWN_REASON",rate(holder.access(),partnerId,2,UUID.randomUUID().toString()).text("code"));
        assertEquals("PARTNER_NOT_FOUND",rate(holder.access(),UUID.randomUUID().toString(),5,null).text("code"));
        assertEquals(403,rate(owner.access(),partnerId,5,null).status(),"a partner does not rate");
        assertEquals(0,rows("SELECT COUNT(*) FROM partner_ratings WHERE partner_id=?",partnerId),"refusals write nothing");

        var first=rate(holder.access(),partnerId,2,BAD_SERVICE);
        assertEquals(200,first.status(),first.json().toString());
        assertEquals("سوء الخدمة",first.text("reasonLabel"));assertFalse(first.json().path("hidden").asBoolean());
        assertEquals(1,rated(partnerId));
        assertEquals(first.json(),rate(holder.access(),partnerId,2,BAD_SERVICE).json(),"a retry changes nothing");
        assertEquals(1,rated(partnerId),"and notifies nobody");
        TIME.advance(Duration.ofSeconds(1));
        assertEquals(200,rate(holder.access(),partnerId,2,CLEANLINESS).status());
        assertEquals(1,rated(partnerId),"a changed reason alone is not notified");
        TIME.advance(Duration.ofSeconds(1));
        assertEquals(200,rate(sara,partnerId,5,null).status());
        assertEquals(2,rated(partnerId),"the family account rates on its own");
        TIME.advance(Duration.ofSeconds(1));
        var changed=rate(holder.access(),partnerId,4,null);
        assertEquals(200,changed.status());assertTrue(changed.json().path("reasonId").isNull());
        assertEquals(3,rated(partnerId),"changed stars are notified");
        assertEquals(2,rows("SELECT COUNT(*) FROM partner_ratings WHERE partner_id=?",partnerId));

        var page=publicRatings(partnerId,"");
        assertEquals(200,page.status(),page.json().toString());
        assertEquals(2,page.json().path("count").asInt());assertEquals("4.5",page.json().path("average").asString());
        assertEquals(1,page.json().path("distribution").get(3).path("count").asInt());assertEquals(1,page.json().path("distribution").get(4).path("count").asInt());
        assertEquals("عضو اختبار",page.json().path("items").get(0).path("memberName").asString(),"newest change first, with the name");
        assertEquals("سارة",page.json().path("items").get(1).path("memberName").asString());
        assertEquals(1,publicRatings(partnerId,"?offset=1&limit=1").json().path("items").size());
        assertEquals(400,publicRatings(partnerId,"?limit=51").status());

        var card=listedItem(owner.created().text("storeId"));
        assertEquals(partnerId,card.path("partnerId").asString());
        assertEquals("4.5",card.path("ratingAverage").asString());assertEquals(2,card.path("ratingCount").asInt());

        var mine=call("GET","/api/v1/partner/ratings",null,owner.access());
        assertEquals(200,mine.status(),mine.json().toString());assertEquals(2,mine.json().path("count").asInt());
        assertEquals("PARTNER_RATED",kind(inbox(owner.access()),"PARTNER_RATED").path("kind").asString());

        // Removing the family account takes its rating with it.
        assertEquals(204,call("DELETE","/api/v1/member/family-accounts/"+made.text("id"),null,holder.access()).status());
        assertEquals(1,publicRatings(partnerId,"").json().path("count").asInt());
        assertEquals(0,rows("SELECT COUNT(*) FROM partner_ratings WHERE account_id=?",made.text("id")));

        // An inactive partner cannot be rated and its ratings are not public.
        assertEquals(204,call("POST","/api/v1/admin/partners/"+partnerId+"/termination",Map.of("reason","إغلاق نهائي"),root).status());
        assertEquals("PARTNER_NOT_ACTIVE",rate(holder.access(),partnerId,5,null).text("code"));
        assertEquals("PARTNER_NOT_FOUND",publicRatings(partnerId,"").text("code"));
        assertEquals(200,call("GET","/api/v1/member/partners/"+partnerId+"/rating",null,holder.access()).status(),"the member still reads its own");
    }
    @Test void aDelegatedEmployeeReadsTheRatingsOfItsOwnPartnerOnly() throws Exception {
        String root=superAccess();var owner=partner();String partnerId=owner.created().text("partnerId");
        assertEquals("PARTNER",jdbc.queryForObject("SELECT level FROM permissions WHERE id=48 AND \"key\"='partner.ratings.view' AND delegable_to_employee",String.class));
        var m=claimedMember(root,plan(root,"تقييم موظف "+UUID.randomUUID(),6,true));String access=login(m.phone(),OK_PIN).access();
        assertEquals(200,rate(access,partnerId,3,BAD_SERVICE).status());

        String withPhone=nextPhone(),withoutPhone=nextPhone();
        assertEquals(201,employee(owner,withPhone,Set.of("partner.ratings.view")).status());
        assertEquals(201,employee(owner,withoutPhone,Set.of("catalog.read")).status());
        var other=partner();String otherPhone=nextPhone();
        assertEquals(201,employee(other,otherPhone,Set.of("partner.ratings.view")).status());

        var asOwner=call("GET","/api/v1/partner/ratings",null,owner.access());
        var asEmployee=call("GET","/api/v1/partner/ratings",null,login(withPhone,EMPLOYEE_PIN).access());
        assertEquals(200,asEmployee.status(),asEmployee.json().toString());
        assertEquals(asOwner.json(),asEmployee.json(),"the same summary and list as the owner");
        assertEquals(1,asEmployee.json().path("count").asInt());
        assertEquals(403,call("GET","/api/v1/partner/ratings",null,login(withoutPhone,EMPLOYEE_PIN).access()).status());

        var elsewhere=call("GET","/api/v1/partner/ratings",null,login(otherPhone,EMPLOYEE_PIN).access());
        assertEquals(200,elsewhere.status());assertEquals(other.created().text("partnerId"),elsewhere.text("partnerId"));
        assertEquals(0,elsewhere.json().path("count").asInt(),"another partner's employee sees its own partner, never this one");

        var staff=login(withPhone,EMPLOYEE_PIN);
        assertEquals(405,call("PUT","/api/v1/partner/ratings",Map.of(),staff.access()).status(),"read-only: the route has no write method");
    }
    @Test void administrationHidesAndRestoresWithAnAuditAndManagesTheReasons() throws Exception {
        String root=superAccess();var owner=partner();String partnerId=owner.created().text("partnerId");
        var m=claimedMember(root,plan(root,"إخفاء "+UUID.randomUUID(),6,true));String access=login(m.phone(),OK_PIN).access();
        assertEquals(200,rate(access,partnerId,1,BAD_SERVICE).status());
        String ratingId=jdbc.queryForObject("SELECT id FROM partner_ratings WHERE partner_id=?",String.class,partnerId).strip();
        var admin=login(account(AccountRole.ADMIN));
        String hide="/api/v1/admin/partner-ratings/"+ratingId+"/hide",restore="/api/v1/admin/partner-ratings/"+ratingId+"/restore";
        assertEquals(403,call("POST",hide,Map.of("reason","مسيء"),admin.access()).status());
        assertEquals(204,roleGrants(root,"ADMIN",Set.of("partner.rating.manage")).status());

        var hidden=call("POST",hide,Map.of("reason","  ألفاظ مسيئة  "),admin.access());
        assertEquals(200,hidden.status(),hidden.json().toString());assertEquals("HIDDEN",hidden.text("status"));
        assertEquals("ألفاظ مسيئة",hidden.text("hiddenReason"));
        assertEquals("ألفاظ مسيئة",call("POST",hide,Map.of("reason","سبب آخر"),admin.access()).text("hiddenReason"),"hiding again changes nothing");
        assertEquals(0,publicRatings(partnerId,"").json().path("count").asInt(),"hidden ratings count nowhere");
        assertTrue(publicRatings(partnerId,"").json().path("average").isNull());
        assertEquals(0,call("GET","/api/v1/partner/ratings",null,owner.access()).json().path("items").size());
        var list=call("GET","/api/v1/admin/partner-ratings?status=HIDDEN&partnerId="+partnerId,null,admin.access());
        assertEquals(1,list.json().path("total").asLong());assertEquals("عضو اختبار",list.json().path("items").get(0).path("memberName").asString());

        int notices=rated(partnerId);
        var edited=rate(access,partnerId,5,null);
        assertTrue(edited.json().path("hidden").asBoolean(),"an edit does not un-hide");
        assertEquals(notices,rated(partnerId),"no notice about a hidden rating");

        TIME.advance(Duration.ofSeconds(1));
        assertEquals("VISIBLE",call("POST",restore,null,admin.access()).text("status"));
        assertEquals(1,publicRatings(partnerId,"").json().path("count").asInt());
        assertEquals(List.of("HIDE","RESTORE"),jdbc.queryForList("SELECT action FROM partner_rating_moderations WHERE rating_id=? ORDER BY created_at",String.class,ratingId));
        assertEquals(admin.json().path("account").path("id").asString(),jdbc.queryForObject("SELECT actor_id FROM partner_rating_moderations WHERE rating_id=? AND action='HIDE'",String.class,ratingId).strip());

        // Reasons: a retried creation adds nothing; a switched-off reason cannot be chosen but keeps its label.
        String label="سبب "+UUID.randomUUID().toString().substring(0,8);
        var created=call("POST","/api/v1/admin/rating-reasons",Map.of("label",label),admin.access());
        assertEquals(201,created.status(),created.json().toString());
        assertEquals(created.text("id"),call("POST","/api/v1/admin/rating-reasons",Map.of("label"," "+label+" "),admin.access()).text("id"));
        assertEquals(200,rate(access,partnerId,3,created.text("id")).status());
        var off=call("PUT","/api/v1/admin/rating-reasons/"+created.text("id"),Map.of("label",label,"active",false,"sortOrder",5),admin.access());
        assertEquals(200,off.status(),off.json().toString());
        assertEquals("UNKNOWN_REASON",rate(access,partnerId,2,created.text("id")).text("code"));
        assertEquals(label,call("GET","/api/v1/member/partners/"+partnerId+"/rating",null,access).text("reasonLabel"));
        var offered=call("GET","/api/v1/public/rating-reasons",null,null).json().toString();
        assertFalse(offered.contains(created.text("id")));
        assertEquals("REASON_LABEL_TAKEN",call("PUT","/api/v1/admin/rating-reasons/"+created.text("id"),Map.of("label","أخرى","active",true,"sortOrder",5),admin.access()).text("code"));
        var all=call("GET","/api/v1/admin/rating-reasons",null,admin.access()).json();
        var ids=new ArrayList<String>();for(var r:all)ids.add(r.path("id").asString());
        Collections.reverse(ids);
        var reordered=call("PUT","/api/v1/admin/rating-reasons/order",Map.of("ids",ids),admin.access());
        assertEquals(200,reordered.status(),reordered.json().toString());
        assertEquals(ids.getFirst(),reordered.json().get(0).path("id").asString());
        Collections.reverse(ids);
        assertEquals(200,call("PUT","/api/v1/admin/rating-reasons/order",Map.of("ids",ids),admin.access()).status());
        assertEquals(204,roleGrants(root,"ADMIN",Set.of()).status());
    }
    @Test void completingAnAccountDeletionErasesTheMembersRatings() throws Exception {
        String root=superAccess();var owner=partner();String partnerId=owner.created().text("partnerId");
        var m=claimedMember(root,plan(root,"حذف تقييم "+UUID.randomUUID(),6,true));
        assertEquals(200,rate(login(m.phone(),OK_PIN).access(),partnerId,1,BAD_SERVICE).status());
        String ratingId=jdbc.queryForObject("SELECT id FROM partner_ratings WHERE account_id=?",String.class,m.id()).strip();
        // A hide history of three rows: the cascade removes it with the rating.
        String base="/api/v1/admin/partner-ratings/"+ratingId;
        assertEquals(200,call("POST",base+"/hide",Map.of("reason","سبب"),root).status());
        TIME.advance(Duration.ofSeconds(1));
        assertEquals(200,call("POST",base+"/restore",null,root).status());
        TIME.advance(Duration.ofSeconds(1));
        assertEquals(200,call("POST",base+"/hide",Map.of("reason","سبب ثان"),root).status());
        assertEquals(3,rows("SELECT COUNT(*) FROM partner_rating_moderations WHERE rating_id=?",ratingId));
        var done=deletionStep(root,processingDeletion(root,m),"completion");
        assertEquals(200,done.status(),done.json().toString());
        assertEquals(0,rows("SELECT COUNT(*) FROM partner_ratings WHERE account_id=?",m.id()));
        assertEquals(0,rows("SELECT COUNT(*) FROM partner_rating_moderations WHERE rating_id=?",ratingId));
    }
    @Test void twoSimultaneousFirstRatingsOfOneAccountStoreOneRowAndNotifyOnce() throws Exception {
        String root=superAccess();var owner=partner();String partnerId=owner.created().text("partnerId");
        var m=claimedMember(root,plan(root,"تزامن تقييم "+UUID.randomUUID(),6,true));String access=login(m.phone(),OK_PIN).access();
        var gate=new CountDownLatch(1);
        try(var pool=Executors.newFixedThreadPool(2)){
            var a=pool.submit(()->{gate.await();return rate(access,partnerId,5,null);});
            var b=pool.submit(()->{gate.await();return rate(access,partnerId,5,null);});gate.countDown();
            var ra=a.get(15,TimeUnit.SECONDS);var rb=b.get(15,TimeUnit.SECONDS);
            assertEquals(200,ra.status(),ra.json().toString());assertEquals(200,rb.status(),rb.json().toString());
            assertEquals(ra.json(),rb.json(),"both answer the one stored rating");
        }
        assertEquals(1,rows("SELECT COUNT(*) FROM partner_ratings WHERE partner_id=?",partnerId));
        assertEquals(1,rated(partnerId),"one notification");
    }
    @Test void aFloodOfRatingChangesIsRefusedAfterTwentyAnHour() throws Exception {
        String root=superAccess();var owner=partner();String partnerId=owner.created().text("partnerId");
        var m=claimedMember(root,plan(root,"حد تقييم "+UUID.randomUUID(),6,true));String access=login(m.phone(),OK_PIN).access();
        for(int i=0;i<20;i++){TIME.advance(Duration.ofSeconds(1));assertEquals(200,rate(access,partnerId,i%2==0?5:4,null).status(),"change "+i);}
        assertEquals(200,rate(access,partnerId,4,null).status(),"the stored rating again uses no place");
        var refused=rate(access,partnerId,5,null);
        assertEquals(429,refused.status());assertEquals("RATE_LIMITED",refused.text("code"));
        assertTrue(refused.headers().firstValue("Retry-After").isPresent());
        assertEquals(4,jdbc.queryForObject("SELECT stars FROM partner_ratings WHERE partner_id=?",Integer.class,partnerId),"a refused change writes nothing");
        assertEquals(20,rated(partnerId),"the new rating and nineteen changes of stars, nothing after the refusal");
    }

    // ---- store categories and open now (V35, owner decisions 2026-12-04) ----
    static final String STORE_CATEGORIES="/api/v1/admin/store-categories";
    Response newCategory(String access,String name) throws Exception {return newCategory(access,UUID.randomUUID(),name);}
    Response newCategory(String access,UUID requestId,String name) throws Exception {
        return call("POST",STORE_CATEGORIES,Map.of("requestId",requestId.toString(),"name",name),access);
    }
    Response categoryIcon(String access,String categoryId,byte[] bytes) throws Exception {
        String boundary="jovx"+UUID.randomUUID();
        var out=new java.io.ByteArrayOutputStream();
        out.write(("--"+boundary+"\r\nContent-Disposition: form-data; name=\"file\"; filename=\"i.bin\"\r\nContent-Type: application/octet-stream\r\n\r\n").getBytes());
        out.write(bytes);out.write(("\r\n--"+boundary+"--\r\n").getBytes());
        var request=HttpRequest.newBuilder(URI.create("http://127.0.0.1:"+port+STORE_CATEGORIES+"/"+categoryId+"/icon"))
            .timeout(Duration.ofSeconds(20)).header("Authorization","Bearer "+access).header("Content-Type","multipart/form-data; boundary="+boundary)
            .PUT(HttpRequest.BodyPublishers.ofByteArray(out.toByteArray())).build();
        var r=client.send(request,HttpResponse.BodyHandlers.ofString());
        return new Response(r.statusCode(),r.body().isBlank()?JSON.nullNode():JSON.readTree(r.body()),r.headers());
    }
    JsonNode publicCategory(String id) throws Exception {
        var list=call("GET","/api/v1/public/store-categories",null,null);assertEquals(200,list.status(),list.json().toString());
        for(var n:list.json().path("items"))if(n.path("id").asString().equals(id))return n;
        return null;
    }
    JsonNode adminCategory(String access,String id) throws Exception {
        for(var n:call("GET",STORE_CATEGORIES,null,access).json())if(n.path("id").asString().equals(id))return n;
        return null;
    }
    void moveStore(String storeId,String categoryId){jdbc.update("UPDATE partner_stores SET category_id=? WHERE id=?",categoryId,storeId);}
    int categoryEvents(String id,String action){return rows("SELECT COUNT(*) FROM category_admin_events WHERE category_id=? AND action=?",id,action);}
    long storesIn(String categoryId,String extra) throws Exception {
        var page=call("GET","/api/v1/public/stores?limit=50&categoryId="+categoryId+extra,null,null);
        assertEquals(200,page.status(),page.json().toString());return page.json().path("total").asLong();
    }

    @Test void migrationV35AddsOrderVisibilityIconAndTheAuditTable() throws Exception {
        assertEquals(4,rows("SELECT COUNT(*) FROM information_schema.columns WHERE table_name='categories' AND column_name IN ('sort_order','hidden','icon_key','request_id')"));
        assertEquals(7,rows("SELECT COUNT(*) FROM information_schema.columns WHERE table_name='category_admin_events'"));
        assertFalse(jdbc.queryForObject("SELECT hidden FROM categories WHERE id=?",Boolean.class,CATEGORY.toString()));
        assertTrue(rows("SELECT sort_order FROM categories WHERE id=?",CATEGORY.toString())>0);
        // An insert of the older code (id and name only) lands visible, without icon, after the last category.
        String raw=UUID.randomUUID().toString();
        int before=rows("SELECT MAX(sort_order) FROM categories");
        jdbc.update("INSERT INTO categories(id,name) VALUES (?,?)",raw,"تصنيف خام "+raw);
        assertTrue(rows("SELECT sort_order FROM categories WHERE id=?",raw)>before,"after the last one");
        assertNull(jdbc.queryForObject("SELECT icon_key FROM categories WHERE id=?",String.class,raw));
        String actorId=account(AccountRole.ADMIN).id().toString();
        String event="INSERT INTO category_admin_events(id,category_id,name,previous_name,actor_id,action,created_at) VALUES (?,?,?,?,?,?,now())";
        assertThrows(Exception.class,()->jdbc.update(event,UUID.randomUUID().toString(),raw,"x",null,actorId,"CATEGORY_MERGED"),"known actions only");
        assertThrows(Exception.class,()->jdbc.update(event,UUID.randomUUID().toString(),raw,"x",null,actorId,"CATEGORY_RENAMED"),"a rename keeps the previous name");
        assertThrows(Exception.class,()->jdbc.update(event,UUID.randomUUID().toString(),raw,"x",null,actorId,"CATEGORIES_REORDERED"),"a reorder names no category");
        jdbc.update(event,UUID.randomUUID().toString(),null,null,null,actorId,"CATEGORIES_REORDERED");
        jdbc.update("DELETE FROM categories WHERE id=?",raw);
    }

    @Test void administrationCreatesRenamesGivesAnIconReordersHidesAndDeletesOnlyAnEmptyCategory() throws Exception {
        String root=superAccess(),suffix=UUID.randomUUID().toString().substring(0,8);
        var admin=login(account(AccountRole.ADMIN));
        assertEquals(403,call("GET",STORE_CATEGORIES,null,admin.access()).status(),"an ADMIN needs partner.create");
        assertEquals(401,call("GET",STORE_CATEGORIES,null,null).status());

        UUID requestId=UUID.randomUUID();
        var made=newCategory(root,requestId,"  مكتبة "+suffix+" ");
        assertEquals(201,made.status(),made.json().toString());
        String id=made.text("id");
        assertEquals("مكتبة "+suffix,made.text("name"));assertFalse(made.json().path("hidden").asBoolean());
        assertTrue(made.json().path("iconUrl").isNull());
        assertEquals(rows("SELECT MAX(sort_order) FROM categories"),made.json().path("sortOrder").asInt(),"after the last one");
        assertEquals(id,newCategory(root,requestId,"اسم آخر").text("id"),"a retried creation returns the same category");
        assertEquals(1,categoryEvents(id,"CATEGORY_CREATED"));
        var taken=newCategory(root,"مكتبه "+suffix);
        assertEquals(409,taken.status());assertEquals("CATEGORY_NAME_TAKEN",taken.text("code"),"same name once Arabic normalized");
        assertEquals("INVALID_CATEGORY_NAME",newCategory(root,"x".repeat(61)).text("code"));

        var renamed=call("PUT",STORE_CATEGORIES+"/"+id,Map.of("name","كتب "+suffix),root);
        assertEquals(200,renamed.status(),renamed.json().toString());assertEquals("كتب "+suffix,renamed.text("name"));
        assertEquals("مكتبة "+suffix,jdbc.queryForObject("SELECT previous_name FROM category_admin_events WHERE category_id=? AND action='CATEGORY_RENAMED'",String.class,id));
        assertEquals(404,call("PUT",STORE_CATEGORIES+"/"+UUID.randomUUID(),Map.of("name","س"),root).status());

        var icon=categoryIcon(root,id,png(300,300));
        assertEquals(200,icon.status(),icon.json().toString());
        String firstKey=jdbc.queryForObject("SELECT icon_key FROM categories WHERE id=?",String.class,id);
        assertTrue(Files.isRegularFile(IMAGES.resolve(firstKey)));
        assertEquals(200,client.send(HttpRequest.newBuilder(URI.create("http://127.0.0.1:"+port+icon.text("iconUrl"))).build(),HttpResponse.BodyHandlers.ofByteArray()).statusCode(),"the icon is public");
        assertEquals(200,categoryIcon(root,id,png(64,64)).status());
        assertFalse(Files.exists(IMAGES.resolve(firstKey)),"the replaced icon is removed");
        assertEquals(2,categoryEvents(id,"CATEGORY_ICON_CHANGED"));
        assertEquals("IMAGE_TYPE_NOT_ALLOWED",categoryIcon(root,id,"not an image".getBytes()).text("code"));

        var all=new ArrayList<String>();for(var n:call("GET",STORE_CATEGORIES,null,root).json())all.add(n.path("id").asString());
        Collections.reverse(all);
        String reorders="SELECT COUNT(*) FROM category_admin_events WHERE action='CATEGORIES_REORDERED' AND category_id IS NULL";
        int before=rows(reorders);
        var reordered=call("PUT",STORE_CATEGORIES+"/order",Map.of("ids",all),root);
        assertEquals(200,reordered.status(),reordered.json().toString());
        for(int i=0;i<all.size();i++){assertEquals(all.get(i),reordered.json().get(i).path("id").asString());assertEquals((i+1)*10,reordered.json().get(i).path("sortOrder").asInt());}
        assertEquals(before+1,rows(reorders));
        assertEquals(200,call("PUT",STORE_CATEGORIES+"/order",Map.of("ids",all),root).status());
        assertEquals(before+1,rows(reorders),"the same order again changes and records nothing");
        assertEquals("INVALID_ORDER",call("PUT",STORE_CATEGORIES+"/order",Map.of("ids",all.subList(1,all.size())),root).text("code"));

        assertTrue(call("PUT",STORE_CATEGORIES+"/"+id+"/visibility",Map.of("hidden",true),root).json().path("hidden").asBoolean());
        assertFalse(call("PUT",STORE_CATEGORIES+"/"+id+"/visibility",Map.of("hidden",false),root).json().path("hidden").asBoolean());
        assertEquals(1,categoryEvents(id,"CATEGORY_HIDDEN"));assertEquals(1,categoryEvents(id,"CATEGORY_SHOWN"));

        // A category with a store, even a suspended one, is never deleted.
        var owner=partner();String store=owner.created().text("storeId");
        moveStore(store,id);
        jdbc.update("UPDATE partner_stores SET status='SUSPENDED' WHERE id=?",store);
        assertEquals(1,adminCategory(root,id).path("storeCount").asInt());assertEquals(0,adminCategory(root,id).path("listedStoreCount").asInt());
        var refused=call("DELETE",STORE_CATEGORIES+"/"+id,null,root);
        assertEquals(409,refused.status());assertEquals("CATEGORY_HAS_STORES",refused.text("code"));
        assertEquals(1,rows("SELECT COUNT(*) FROM categories WHERE id=?",id));
        jdbc.update("UPDATE partner_stores SET status='ACTIVE' WHERE id=?",store);moveStore(store,CATEGORY.toString());

        String key=jdbc.queryForObject("SELECT icon_key FROM categories WHERE id=?",String.class,id);
        assertEquals(204,call("DELETE",STORE_CATEGORIES+"/"+id,null,root).status());
        assertEquals(0,rows("SELECT COUNT(*) FROM categories WHERE id=?",id));
        assertFalse(Files.exists(IMAGES.resolve(key)),"its icon is removed");
        assertEquals(1,categoryEvents(id,"CATEGORY_DELETED"),"the history stays");
        assertEquals(404,call("DELETE",STORE_CATEGORIES+"/"+id,null,root).status());

        // The older route still creates a category, visible, at the end, and audited.
        var older=reference("categories","تصنيف قديم "+suffix,root);
        assertEquals(200,older.status());
        assertEquals(1,categoryEvents(older.text("id"),"CATEGORY_CREATED"));
        assertEquals(older.text("id"),reference("categories","تصنيف قديم "+suffix,root).text("id"),"the same name returns it");
    }

    @Test void thePublicListCountsListedStoresAndLeavesOutHiddenAndEmptyCategoriesWhoseStoresStayListed() throws Exception {
        String root=superAccess(),suffix=UUID.randomUUID().toString().substring(0,8);
        String shown=newCategory(root,"عرض "+suffix).text("id"),empty=newCategory(root,"فارغ "+suffix).text("id");
        var owner=partner();var other=partner();
        String a=owner.created().text("storeId"),b=other.created().text("storeId");
        var second=call("POST","/api/v1/partner/stores",storeBody("فرع موقوف "+suffix),owner.access());assertEquals(201,second.status(),second.json().toString());
        String suspended=second.text("storeId");
        String secondStatus=jdbc.queryForObject("SELECT status FROM partner_stores WHERE id=?",String.class,suspended);
        moveStore(a,shown);moveStore(b,shown);moveStore(suspended,shown);
        jdbc.update("UPDATE partner_stores SET status='SUSPENDED' WHERE id=?",suspended);

        var item=publicCategory(shown);
        assertNotNull(item);assertEquals(2,item.path("storeCount").asInt(),"the suspended store is not counted");
        assertEquals("عرض "+suffix,item.path("name").asString());assertTrue(item.path("iconUrl").isNull());
        assertNull(publicCategory(empty),"a category without a listed store is left out");
        assertEquals(storesIn(shown,""),item.path("storeCount").asLong(),"the same count as the stores list");

        assertEquals(200,call("PUT",STORE_CATEGORIES+"/"+shown+"/visibility",Map.of("hidden",true),root).status());
        assertNull(publicCategory(shown),"hidden");
        assertEquals(2,storesIn(shown,""),"its stores stay listed and the filter still works");
        String storeName=jdbc.queryForObject("SELECT name FROM partner_stores WHERE id=?",String.class,a);
        var search=call("GET","/api/v1/public/stores?limit=50&q="+java.net.URLEncoder.encode(storeName,java.nio.charset.StandardCharsets.UTF_8),null,null);
        assertTrue(storeIds(search).contains(a),"and search finds them");

        assertEquals(200,call("PUT",STORE_CATEGORIES+"/"+shown+"/visibility",Map.of("hidden",false),root).status());
        jdbc.update("UPDATE partner_owners SET status='SUSPENDED' WHERE id=?",other.created().text("partnerId"));
        assertEquals(1,publicCategory(shown).path("storeCount").asInt(),"a suspended partner's store is not counted");
        jdbc.update("UPDATE partner_owners SET status='ACTIVE' WHERE id=?",other.created().text("partnerId"));

        // The public list follows the administration order.
        var ids=new ArrayList<String>();for(var n:call("GET",STORE_CATEGORIES,null,root).json())ids.add(n.path("id").asString());
        ids.remove(shown);ids.addFirst(shown);
        assertEquals(200,call("PUT",STORE_CATEGORIES+"/order",Map.of("ids",ids),root).status());
        assertEquals(shown,call("GET","/api/v1/public/store-categories",null,null).json().path("items").get(0).path("id").asString());

        for(String s:List.of(a,b,suspended))moveStore(s,CATEGORY.toString());
        jdbc.update("UPDATE partner_stores SET status=? WHERE id=?",secondStatus,suspended);
    }

    @Test void aHiddenCategoryLeavesTheChoiceAndTakesNoNewStoreWhileItsStoresKeepIt() throws Exception {
        String root=superAccess(),suffix=UUID.randomUUID().toString().substring(0,8);
        String hidden=newCategory(root,"مخفي "+suffix).text("id");
        var owner=partner();String store=owner.created().text("storeId"),partnerPath=partnerPath(owner);
        moveStore(store,hidden);
        assertTrue(call("GET","/api/v1/reference-data",null,root).json().toString().contains(hidden),"visible: offered");
        assertEquals(200,call("PUT",STORE_CATEGORIES+"/"+hidden+"/visibility",Map.of("hidden",true),root).status());
        assertFalse(call("GET","/api/v1/reference-data",null,root).json().toString().contains(hidden),"hidden: not offered");

        var registration=registration(nextPhone());registration.put("categoryId",hidden);
        var refused=call("POST","/api/v1/admin/partners",registration,root);
        assertEquals(400,refused.status());assertEquals("INVALID_LOCATION_OR_CATEGORY",refused.text("code"));
        var branch=storeBody("فرع "+suffix);branch.put("categoryId",hidden);
        assertEquals(400,call("POST","/api/v1/partner/stores",branch,owner.access()).status(),"no new store in it");

        var keep=storeBody("متجر "+suffix);keep.put("categoryId",hidden);
        assertEquals(204,call("PUT",partnerPath+"/stores/"+store,keep,root).status(),"a store already in it keeps it");
        var other=call("POST","/api/v1/partner/stores",storeBody("فرع آخر "+suffix),owner.access());assertEquals(201,other.status());
        assertEquals(400,call("PUT",partnerPath+"/stores/"+other.text("storeId"),keep,root).status(),"no store moves into it");

        assertEquals(200,call("PUT",STORE_CATEGORIES+"/"+hidden+"/visibility",Map.of("hidden",false),root).status());
        assertEquals(204,call("PUT",partnerPath+"/stores/"+other.text("storeId"),keep,root).status(),"shown again: open to stores");
    }

    @Test void openNowFollowsTheDamascusClockOvernightHoursAndClosedDays() throws Exception {
        String root=superAccess(),category=newCategory(root,"ساعات "+UUID.randomUUID().toString().substring(0,8)).text("id");
        var night=partner();var unknown=partner();
        String evening=night.created().text("storeId"),noHours=unknown.created().text("storeId");
        // Every day 18:00-02:00 except Friday, which is closed (week()).
        assertEquals(204,call("PUT","/api/v1/partner/stores/"+evening+"/hours",Map.of("days",week()),night.access()).status());
        moveStore(evening,category);moveStore(noHours,category);
        LocalDate thursday=damascusToday();while(thursday.getDayOfWeek()!=DayOfWeek.THURSDAY)thursday=thursday.plusDays(1);
        try{
            assertEquals(2,storesIn(category,""));assertEquals(2,storesIn(category,"&openNow=false"));
            Map<LocalDateTime,Integer> expected=new LinkedHashMap<>();
            expected.put(thursday.atTime(12,0),0);
            expected.put(thursday.atTime(18,0),1);
            expected.put(thursday.atTime(23,59),1);
            expected.put(thursday.plusDays(1).atTime(0,0),1);   // Thursday's late hours run into Friday
            expected.put(thursday.plusDays(1).atTime(1,59),1);
            expected.put(thursday.plusDays(1).atTime(2,0),0);
            expected.put(thursday.plusDays(1).atTime(19,0),0);  // Friday is closed
            expected.put(thursday.plusDays(2).atTime(1,0),0);   // nothing carries over from a closed Friday
            expected.put(thursday.plusDays(2).atTime(18,30),1);
            for(var e:expected.entrySet()){
                TIME.instant=e.getKey().atZone(DAMASCUS).toInstant();
                var page=call("GET","/api/v1/public/stores?limit=50&openNow=true&categoryId="+category+"&sort=NAME",null,null);
                assertEquals(200,page.status(),page.json().toString());
                assertEquals((long)e.getValue(),page.json().path("total").asLong(),e.getKey().toString());
                if(e.getValue()==1)assertEquals(List.of(evening),storeIds(page),"the store without hours is never open");
            }
            assertEquals("INVALID_QUERY",call("GET","/api/v1/public/stores?openNow=yes",null,null).text("code"));
        }finally{
            TIME.instant=START;
            moveStore(evening,CATEGORY.toString());moveStore(noHours,CATEGORY.toString());
        }
    }

    // ---- sign in by the scanned printed card (owner decision 2026-12-14) ----
    Response cardState(String code) throws Exception {return call("POST","/api/v1/member/card-state",Map.of("cardCode",code),null);}
    Response cardLogin(String code,String pin) throws Exception {return call("POST","/api/v1/member/card-login",Map.of("cardCode",code,"pin",pin),null);}
    int failedAttempts(String account){return jdbc.queryForObject("SELECT failed_pin_attempts FROM users WHERE id=?",Integer.class,account);}
    static Set<String> names(JsonNode node){var names=new TreeSet<String>();node.propertyNames().forEach(names::add);return names;}

    @Test void theScannedCardOpensTheScreenOfItsStateAndTheRightPinSignsTheMemberIn() throws Exception {
        String root=superAccess(),planId=plan(root,"بطاقة دخول "+UUID.randomUUID(),6,true),phone=nextPhone(),code=stockCard(root);
        // Not recognised: in stock (no member), not in the table, malformed. One answer.
        for(String unknown:List.of(code,"UNKNOWN-CARD-9","a b"))
            {var r=cardState(unknown);assertEquals(200,r.status(),r.json().toString());assertEquals("UNKNOWN",r.text("state"),unknown);assertEquals(Set.of("state"),names(r.json()),"nothing else is revealed");}
        var noMember=cardLogin(code,"048291");var noSuchCard=cardLogin("UNKNOWN-CARD-9","048291");var malformed=cardLogin("a b","048291");
        for(var r:List.of(noMember,noSuchCard,malformed)){assertEquals(401,r.status());assertEquals("INVALID_CREDENTIALS",r.text("code"));}

        var sold=sell(root,UUID.randomUUID(),phone,code,planId);assertEquals(200,sold.status(),sold.json().toString());
        assertEquals("NEW",cardState(code).text("state"));
        assertEquals(401,cardLogin(code,"048291").status(),"no PIN before the card claim");
        assertEquals(0,failedAttempts(sold.text("memberId")),"nothing to count before the claim");
        assertEquals(200,claim(code,phone,"048291").status());
        assertEquals("ACTIVATED",cardState(" "+code+" ").text("state"));

        var byCard=cardLogin(code,"048291");
        assertEquals(200,byCard.status(),byCard.json().toString());
        var byPhone=login(phone,"048291");assertEquals(200,byPhone.status());
        assertEquals(names(byPhone.json()),names(byCard.json()),"the same JSON as /auth/login");
        assertEquals(names(byPhone.json().path("account")),names(byCard.json().path("account")));
        assertEquals(names(byPhone.json().path("session")),names(byCard.json().path("session")));
        assertEquals(sold.text("memberId"),byCard.json().path("account").path("id").asString());
        assertEquals("MEMBER",byCard.json().path("account").path("role").asString());
        assertEquals("no-store",byCard.headers().firstValue("Cache-Control").orElse(""));
        var byCardAgain=cardLogin(code,"048291");assertEquals(200,byCardAgain.status());
        var me=call("GET","/api/v1/member/me",null,byCardAgain.access());
        assertEquals(200,me.status(),me.json().toString());assertEquals(sold.text("memberNumber"),me.text("memberNumber"));
        assertEquals(401,call("GET","/api/v1/member/me",null,byCard.access()).status(),"a newer sign-in ends the older session, as by phone");
        assertEquals(2,jdbc.queryForObject("SELECT COUNT(*) FROM identity_auth_events WHERE account_id=? AND action='LOGIN_SUCCESS_CARD'",Integer.class,sold.text("memberId")),"the audit trail says it came through the card");
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM identity_auth_events WHERE account_id=? AND action='LOGIN_SUCCESS'",Integer.class,sold.text("memberId")));

        var wrong=cardLogin(code,"048292");
        assertEquals(401,wrong.status());assertEquals(noSuchCard.text("code"),wrong.text("code"),"a wrong PIN looks like an unknown card");
        assertEquals(Set.of("code","status"),names(wrong.json()));assertEquals(noSuchCard.json(),wrong.json());
        assertEquals(1,failedAttempts(sold.text("memberId")));
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM identity_auth_events WHERE account_id=? AND action='LOGIN_FAILURE_CARD'",Integer.class,sold.text("memberId")));
        assertEquals(200,cardLogin(code,"048291").status());assertEquals(0,failedAttempts(sold.text("memberId")),"a right PIN clears the counter");

        // The same rules as by phone: an expired membership still signs in, a withdrawn account does not.
        TIME.advance(Duration.ofDays(400));
        var expired=cardLogin(code,"048291");assertEquals(200,expired.status(),expired.json().toString());
        assertEquals("EXPIRED",call("GET","/api/v1/member/me",null,expired.access()).text("state"));
    }

    @Test void aSuspendedCardIsRefusedBeforeAnyPinCheckAndCountsNothingButPhoneSignInStillWorks() throws Exception {
        String root=superAccess(),planId=plan(root,"إيقاف الدخول "+UUID.randomUUID(),6,true);
        var m=claimedMember(root,planId);
        assertEquals(204,call("POST","/api/v1/admin/members/"+m.id()+"/card/suspension",null,root).status());
        assertEquals("SUSPENDED",cardState(m.code()).text("state"));
        for(String pin:List.of("048291","000000","000000","000000","000000","000000","000000")){
            var r=cardLogin(m.code(),pin);assertEquals(409,r.status(),pin);assertEquals("CARD_SUSPENDED",r.text("code"));
        }
        assertEquals(0,failedAttempts(m.id()),"no attempt counted, however many PINs");
        assertNull(jdbc.queryForObject("SELECT locked_until FROM users WHERE id=?",java.sql.Timestamp.class,m.id()));
        assertEquals(0,jdbc.queryForObject("SELECT COUNT(*) FROM identity_auth_events WHERE account_id=? AND action LIKE '%_CARD'",Integer.class,m.id()));
        var byPhone=login(m.phone(),"048291");
        assertEquals(200,byPhone.status(),"signing in by phone is unchanged");
        // A suspended card of an account never activated is also suspended, not new.
        String phone=nextPhone(),code=stockCard(root);var sold=sell(root,UUID.randomUUID(),phone,code,planId);
        assertEquals("NEW",cardState(code).text("state"));
        assertEquals(204,call("POST","/api/v1/admin/members/"+sold.text("memberId")+"/card/suspension",null,root).status());
        assertEquals("SUSPENDED",cardState(code).text("state"));
        assertEquals("CARD_SUSPENDED",cardLogin(code,"048291").text("code"));
    }

    @Test void wrongPinsByCardAndByPhoneCountOnOneCounterAndALockedAccountIsLockedForBoth() throws Exception {
        String root=superAccess(),planId=plan(root,"قفل البطاقة "+UUID.randomUUID(),6,true);
        // By card first, then the right PIN by phone and by card: both locked.
        var m=claimedMember(root,planId);
        for(int i=0;i<4;i++)assertEquals(401,cardLogin(m.code(),"000000").status());
        var locked=cardLogin(m.code(),"000000");
        assertEquals(423,locked.status());assertEquals("ACCOUNT_LOCKED",locked.text("code"));assertTrue(locked.headers().firstValue("Retry-After").isPresent());
        var byPhone=login(m.phone(),"048291");assertEquals(423,byPhone.status());assertEquals("ACCOUNT_LOCKED",byPhone.text("code"));
        assertEquals(423,cardLogin(m.code(),"048291").status());
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM identity_auth_events WHERE account_id=? AND action='LOGIN_LOCKED_CARD'",Integer.class,m.id()));
        TIME.advance(Duration.ofMinutes(15));
        assertEquals(200,login(m.phone(),"048291").status(),"the lock ends on time, for both");
        assertEquals(200,cardLogin(m.code(),"048291").status());

        // By phone first, then the right PIN by card; and a count that is split between the two ways.
        var n=claimedMember(root,planId);
        for(int i=0;i<4;i++)assertEquals(401,login(n.phone(),"000000").status());
        assertEquals(423,login(n.phone(),"000000").status());
        var refused=cardLogin(n.code(),"048291");assertEquals(423,refused.status());assertEquals("ACCOUNT_LOCKED",refused.text("code"));
        assertEquals("ACTIVATED",cardState(n.code()).text("state"),"the state is not the lock: the app opens the PIN screen and learns it there");
        var o=claimedMember(root,planId);
        assertEquals(401,cardLogin(o.code(),"000000").status());assertEquals(401,login(o.phone(),"000000").status());
        assertEquals(401,cardLogin(o.code(),"000000").status());assertEquals(401,login(o.phone(),"000000").status());
        assertEquals(4,failedAttempts(o.id()));
        assertEquals(423,cardLogin(o.code(),"000000").status(),"the fifth wrong PIN, whichever way it was typed, locks");
        assertEquals(423,login(o.phone(),"048291").status());
    }

    @Test void aFamilyAccountCannotBeReachedThroughTheHoldersCard() throws Exception {
        String root=superAccess(),planId=plan(root,"عائلة وبطاقة "+UUID.randomUUID(),6,true);
        var m=claimedMember(root,planId);var holder=login(m.phone(),"048291");String saraPhone=nextPhone();
        var made=call("POST","/api/v1/member/family-accounts",Map.of("requestId",UUID.randomUUID(),"name","سارة","phone",saraPhone,"pin","135790"),holder.access());
        assertEquals(201,made.status(),made.json().toString());String saraId=made.text("id");
        // The card is the holder's: Sara's PIN does not open it, and it never opens Sara.
        var withSarasPin=cardLogin(m.code(),"135790");assertEquals(401,withSarasPin.status());assertEquals("INVALID_CREDENTIALS",withSarasPin.text("code"));
        assertEquals(0,failedAttempts(saraId),"Sara's counter is not touched");
        var withHoldersPin=cardLogin(m.code(),"048291");assertEquals(200,withHoldersPin.status());
        assertEquals(m.id(),withHoldersPin.json().path("account").path("id").asString());assertEquals("MEMBER",withHoldersPin.json().path("account").path("role").asString());
        assertEquals(saraId,jdbc.queryForObject("SELECT id FROM users WHERE phone_e164=?",String.class,saraPhone));
        assertNotEquals(saraId,withHoldersPin.json().path("account").path("id").asString());
        // Sara keeps signing in by phone; her phone is no card code.
        var sara=login(saraPhone,"135790");assertEquals(200,sara.status());assertEquals("FAMILY_MEMBER",sara.json().path("account").path("role").asString());
        assertEquals("UNKNOWN",cardState(saraPhone).text("state"));assertEquals("UNKNOWN",cardState(saraId).text("state"));
        assertEquals(401,cardLogin(saraId,"135790").status());
    }

    @Test void thePublicCardRoutesHaveTheirOwnRateLimitBuckets() throws Exception {
        for(int i=0;i<25;i++)assertEquals(401,cardLogin("UNKNOWN-CARD-9","048291").status());
        var limited=cardLogin("UNKNOWN-CARD-9","048291");
        assertEquals(429,limited.status());assertEquals("RATE_LIMITED",limited.text("code"));assertTrue(limited.headers().firstValue("Retry-After").isPresent());
        assertEquals(401,login("not-a-phone","048291").status(),"phone sign-in has its own bucket");
        assertEquals("UNKNOWN",cardState("UNKNOWN-CARD-9").text("state"),"so has the state route");
        for(int i=0;i<24;i++)assertEquals(200,cardState("UNKNOWN-CARD-9").status());
        assertEquals(429,cardState("UNKNOWN-CARD-9").status());
        assertEquals(400,call("POST","/api/v1/member/claim",Map.of("cardCode","UNKNOWN-CARD-9","phone","+12025550100","pin","048291"),null).status(),"the claim bucket is untouched");
        TIME.advance(Duration.ofMinutes(15));
        assertEquals(401,cardLogin("UNKNOWN-CARD-9","048291").status());assertEquals(200,cardState("UNKNOWN-CARD-9").status());
        var tooLarge=call("POST","/api/v1/member/card-state","{\"cardCode\":\""+"A".repeat(5000)+"\"}",null);assertEquals(413,tooLarge.status());
        assertEquals(400,call("POST","/api/v1/member/card-login",Map.of("cardCode","JVXC-1","pin","12345"),null).status());
        assertEquals(401,call("GET","/api/v1/member/card-state",null,null).status());
    }

    // ---- a phone typed without a country code is a Syrian number (owner decision 2026-12-14) ----
    /** Syrian mobiles +963944xxxxxx: 944 is assigned, and six digits make a valid number. */
    static final AtomicInteger SYRIAN=new AtomicInteger(100000);
    String nextSyrian(){return "+963944"+SYRIAN.getAndIncrement();}
    /** The five ways a member types one Syrian number, plus one with separators. */
    static List<String> spellings(String e164){
        String national=e164.substring(4);
        return List.of(e164,"00"+e164.substring(1),"0"+national,national,e164.substring(1),"0"+national.substring(0,3)+" "+national.substring(3,6)+" "+national.substring(6));
    }
    UUID syrianAccount(AccountRole role,String phone){UUID id=UUID.randomUUID();accounts.create(id,"Test person",phone,role,"048291");return id;}

    @Test void signInWorksWithEverySpellingOfTheStoredSyrianPhone() throws Exception {
        String phone=nextSyrian();UUID id=syrianAccount(AccountRole.SUPER_ADMIN,phone);
        for(String typed:spellings(phone)){
            var r=login(typed,"048291");
            assertEquals(200,r.status(),typed+" "+r.json());
            assertEquals(id.toString(),r.json().path("account").path("id").asString(),typed);
        }
        assertEquals(401,login("2025550101","048291").status(),"a foreign number without its country code is not a sign-in");
    }

    @Test void wrongPinsInDifferentSpellingsCountOnOneLockoutCounter() throws Exception {
        String phone=nextSyrian();UUID id=syrianAccount(AccountRole.SUPER_ADMIN,phone);
        var typed=spellings(phone);
        for(int i=0;i<4;i++){
            assertEquals(401,login(typed.get(i),"000000").status(),typed.get(i));
            assertEquals(i+1,rows("SELECT failed_pin_attempts FROM users WHERE id=?",id.toString()),"one counter, whatever the spelling");
        }
        assertEquals(423,login(typed.get(4),"000000").status());
        assertEquals(423,login(typed.get(5),"048291").status(),"the right PIN does not pass the lock, in any spelling");
        assertEquals(5,rows("SELECT failed_pin_attempts FROM users WHERE id=?",id.toString()));
        assertEquals(1,rows("SELECT COUNT(*) FROM users WHERE phone_e164=?",phone));
    }

    @Test void theCardIsClaimedWithTheLocalFormAndTheSaleRefusesTheSameNumberTypedAnotherWay() throws Exception {
        String root=superAccess(),planId=plan(root,"محلي "+UUID.randomUUID(),6,true),phone=nextSyrian(),national=phone.substring(4),code=stockCard(root);
        UUID request=UUID.randomUUID();
        var sold=sell(root,request,"0"+national,code,planId);
        assertEquals(200,sold.status(),sold.json().toString());
        assertEquals(phone,jdbc.queryForObject("SELECT phone_e164 FROM users WHERE id=?",String.class,sold.text("memberId")),"stored as E.164");
        assertEquals(200,sell(root,request,national,code,planId).status(),"the same sale retried with another spelling is the same sale");
        var duplicate=sell(root,UUID.randomUUID(),"00"+phone.substring(1),stockCard(root),planId);
        assertEquals(409,duplicate.status());assertEquals("PHONE_ALREADY_REGISTERED",duplicate.text("code"));

        var other=claim(code,"0"+nextSyrian().substring(4),"048291");
        assertEquals(400,other.status());assertEquals("CARD_CLAIM_REJECTED",other.text("code"),"another number does not claim the card");
        var claimed=claim(code,"0"+national,"048291");
        assertEquals(200,claimed.status(),claimed.json().toString());
        for(String typed:spellings(phone))assertEquals(200,login(typed,"048291").status(),typed);
        // The member number still signs in, loosely typed.
        String number=sold.text("memberNumber");
        assertEquals(200,login(number,"048291").status());
        assertEquals(200,login(number.toLowerCase(Locale.ROOT).replace("-"," "),"048291").status());
    }

    @Test void aForgottenPinIsResetWithThePhoneTypedLocally() throws Exception {
        String root=superAccess(),planId=plan(root,"استرداد محلي "+UUID.randomUUID(),6,true),phone=nextSyrian(),national=phone.substring(4),code=stockCard(root);
        assertEquals(200,sell(root,UUID.randomUUID(),phone,code,planId).status());
        assertEquals(200,claim(code,"0"+national,"048291").status());
        var done=resetPin("0"+national,printedRecovery(code),"135790");
        assertEquals(200,done.status(),done.json().toString());
        assertEquals(200,login(national,"135790").status());
        assertEquals(400,resetPin("2025550101",printedRecovery(code),"246802").status(),"a foreign number without its country code recovers nothing");
    }

    @Test void aFamilyAccountTypedLocallyIsStoredAsE164AndTheSameNumberAnotherWayIsRefused() throws Exception {
        String root=superAccess();var m=claimedMember(root,plan(root,"عائلة محلية "+UUID.randomUUID(),6,true));String member=login(m.phone(),"048291").access();
        String phone=nextSyrian(),national=phone.substring(4);
        var made=call("POST","/api/v1/member/family-accounts",Map.of("requestId",UUID.randomUUID(),"name","سارة","phone","0"+national,"pin","135790"),member);
        assertEquals(201,made.status(),made.json().toString());
        assertEquals(phone,jdbc.queryForObject("SELECT phone_e164 FROM users WHERE id=?",String.class,made.text("id")));
        var duplicate=call("POST","/api/v1/member/family-accounts",Map.of("requestId",UUID.randomUUID(),"name","منى","phone",phone.substring(1),"pin","135790"),member);
        assertEquals(409,duplicate.status());assertEquals("PHONE_ALREADY_REGISTERED",duplicate.text("code"));
        assertEquals(200,login(national,"135790").status());
    }

    @Test void aPartnerTypedLocallyIsStoredAsE164AndTheSameNumberAnotherWayConflicts() throws Exception {
        String root=superAccess();String phone=nextSyrian(),national=phone.substring(4);
        var created=create(root,"0"+national);
        assertEquals(201,created.status(),created.json().toString());
        assertEquals(phone,jdbc.queryForObject("SELECT phone_e164 FROM users WHERE id=?",String.class,created.text("accountId")),"stored as E.164");
        var again=create(root,"00"+phone.substring(1));
        assertEquals(409,again.status(),again.json().toString());assertEquals("CONFLICT",again.text("code"));
    }
}
