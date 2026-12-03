(ns pantry.sample
  (:require [clojure.string :as str]))

(defn labels [items]
  (for [item items]
    (if (seq item)
      {:item item
       :matches [(filter #(str/starts-with? %
                                          "a")
                         item)
                 #{:ready
                   :pending}
                 #?(:clj :jvm
                    :cljs :js)
                 #?@(:clj [:server]
                     :cljs [:client])
                 #:example{:form
                   '[(defn fake []
                       :quoted
                     )]}]}
      {})))

(defprotocol Render
  (render [this]))
