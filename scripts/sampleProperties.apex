// Seed fictional listings using the same placeholder PNG as PropertyListControllerTest.
String png = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jR1sAAAAASUVORK5CYII=';
List<String> cities = new List<String>{'Chennai','Coimbatore','Madurai','Salem','Tiruchirappalli'};
List<String> pins = new List<String>{'600001','641001','625001','636001','620001'};
List<String> sites = new List<String>{'Palm Court','Jasmine Gardens','Lakeview Heights','Cedar Park','Lotus Plaza'};
List<String> styles = new List<String>{'Furnished','Semi-Furnished','Unfurnished'};
Set<String> existing = new Set<String>();
for (Property__c p : [SELECT Name FROM Property__c WHERE Name LIKE 'Palm Court %' OR Name LIKE 'Jasmine Gardens %' OR Name LIKE 'Lakeview Heights %' OR Name LIKE 'Cedar Park %' OR Name LIKE 'Lotus Plaza %' OR Name LIKE 'Sample - %']) {
    existing.add(p.Name.removeStart('Sample - '));
}
for (Integer i = 0; i < 25; i++) {
    Integer city = Math.mod(i,5);
    Integer site = i / 5;
    String label = sites[site] + ' ' + (101+i);
    if (existing.contains(label)) continue;
    Property__c listing = new Property__c(
        Name=label, Address__c=(101+i) + ' Demo Lane, ' + sites[site],
        City__c=cities[city], State__c='Tamil Nadu', Postal_Code__c=pins[city],
        Country__c='India', Type__c=site == 4 ? 'Commercial' : 'Residential',
        Rent__c=12000 + 1500*i, Status__c=Math.mod(i,4)==0 ? 'Occupied' : 'Available',
        Furnishing_Status__c=styles[Math.mod(i,3)],
        Description__c='Fictional listing for testing. Image is a placeholder.'
    );
    PropertyCreationService.createProperty(JSON.serialize(listing),
        new List<String>{'property-'+i+'.png'}, new List<String>{png});
}
