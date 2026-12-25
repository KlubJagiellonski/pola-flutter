enum CompanyChoice { prefer, avoid }

String companyKey(String name) =>
    name.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
