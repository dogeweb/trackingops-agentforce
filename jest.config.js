const { jestConfig } = require('@salesforce/sfdx-lwc-jest/config');

module.exports = {
    ...jestConfig,
    collectCoverageFrom: [
        'force-app/main/default/lwc/**/*.js',
        '!force-app/main/default/lwc/**/__tests__/**'
    ],
    // Exclude generated local conversion artifacts from the source test contract.
    testMatch: ['<rootDir>/force-app/main/default/lwc/**/__tests__/**/*.js']
};
