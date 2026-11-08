/* global malarkey:false, moment:false */
(function () {
  "use strict";

  angular
    .module("minyan")
    .constant("malarkey", malarkey)
    .constant("moment", moment)
    .constant("SERVER_URL", {
      //PROD: "http://localhost:4000"
      PROD: window.MINYAN_API_URL || "https://minyanim.herokuapp.com" // eslint-disable-line angular/window-service
      //PROD: "http://159.89.237.130"
    });
})();
