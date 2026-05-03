// Official sqflite_common_ffi_web service worker
'use strict';
const DB_VERSION = 1;
const DB_NAME = 'health_form';
self.oninstall = function (event) {
  console.log('sqflite_sw.js installed');
};
self.onactivate = function (event) {
  console.log('sqflite_sw.js activated');
};
self.onfetch = function (event) {};
