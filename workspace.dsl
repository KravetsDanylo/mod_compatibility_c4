workspace "Система управління залежностями та забезпечення сумісності ігрових модифікацій" "Модель C4 системи (ЛР № 8, Кравець Данило, ОІ-33)" {

    !impliedRelationships false

    configuration {
        scope softwaresystem
    }

    model {

        // Особи - основні актори діаграми прецедентів ЛР № 6
        player = person "Гравець" "Прив'язує обліковий запис Steam, формує профілі модифікацій для своїх ігор, подає скарги та звіти про конфлікти"
        author = person "Автор модифікації" "Публікує модифікації та їхні нові версії з деклараціями залежностей і конфліктів"
        curator = person "Куратор контенту" "Модерує нові публікації, розглядає скарги та звіти про конфлікти"
        admin = person "Адміністратор системи" "Веде каталог ігор, розглядає апеляції авторів, переглядає звіти та статистику"
        publisher = person "Представник видавця гри" "Повідомляє про офіційну несумісність модифікацій з новими версіями гри"

        // Зовнішні системи - другорядні актори ЛР № 6
        steam = softwareSystem "Steam Web API" "Зовнішній сервіс Valve: підтверджує обліковий запис Steam і повертає перелік ігор гравця" "External"
        s3 = softwareSystem "Хмарне сховище S3" "Зовнішнє S3-сумісне сховище архівів і скріншотів модифікацій" "External"

        // Розроблювана система
        modsys = softwareSystem "Система управління залежностями та забезпечення сумісності ігрових модифікацій" "Публікація й модерація модифікацій, перевірка сумісності профілів і обчислення Load Order, верифікація ліцензії гри, центр сповіщень" {

            // збільшений блок, щоб довга назва системи повністю вміщалася
            tags "Main"

            // Архітектурні рішення (записи ADR у форматі adr-tools)
            !adrs docs/adrs

            // Рівень 2 - контейнери (стиль: клієнт-сервер + модульний моноліт, ADR-01)
            web = container "Веб-застосунок" "Інтерфейс для всіх п'яти ролей: профілі й Load Order, публікація, черга модерації, звернення, каталог ігор, центр сповіщень" "TypeScript, React (SPA)" "Browser"
            webserver = container "Веб-сервер" "Роздає файли веб-застосунку (HTML, JS, CSS) у браузер користувача" "nginx"
            api = container "API-застосунок" "Модульний моноліт: логіка всіх прецедентів, перевірка сумісності й обчислення Load Order, перевірка ролей, інтеграція зі Steam і S3, сповіщення" "Java 21, Spring Boot" {

                // Рівень 3 - компоненти (стиль: шари з портами й адаптерами, ADR-04)
                group "Шар представлення" {
                    secFilter = component "Фільтр безпеки" "Перевіряє сесію та роль користувача; запит без потрібної ролі відхиляє з HTTP 403 (UC-01, QR-03)" "Spring Security"
                    accountCtl = component "Контролер облікових записів і профілів" "Приймає запити входу, прив'язки Steam і роботи з профілями модифікацій (UC-01 – UC-07)" "Spring Web, REST-контролер"
                    modCtl = component "Контролер модерації" "Приймає запити форми модерації та звернення гравців і авторів (UC-08, UC-11 – UC-14)" "Spring Web, REST-контролер"
                    adminCtl = component "Контролер адміністрування й сповіщень" "Приймає запити каталогу ігор, офіційної несумісності, статистики та центру сповіщень (UC-15 – UC-17)" "Spring Web, REST-контролер"
                    pubCtl = component "Контролер публікацій" "Приймає запити форми публікації модифікації (UC-09)" "Spring Web, REST-контролер"
                }

                group "Шар застосунку й домену" {
                    accountSvc = component "Сервіс облікових записів" "Вхід за паролем і через Steam OpenID, прив'язка Steam, верифікація ліцензії гри (UC-01 – UC-03)" "Spring-сервіс"
                    profileMgr = component "Керування профілями" "Створення й зміна профілів, ручна зміна Load Order, експорт та імпорт маніфесту (UC-04, UC-06, UC-07)" "Spring-сервіс"
                    compatSvc = component "Сервіс сумісності" "Будує граф залежностей, шукає відсутні залежності й конфлікти, обчислює Load Order топологічним сортуванням (UC-05)" "Java-модуль"
                    modMgr = component "Керування модерацією" "Черга модерації, схвалення й відхилення версій, статуси якості, розгляд скарг, звітів і апеляцій (UC-08, UC-11 – UC-14)" "Spring-сервіс"
                    adminSvc = component "Сервіс сповіщень і адміністрування" "Центр сповіщень, каталог ігор, офіційна несумісність і сповіщення гравців, статистика (UC-15 – UC-17)" "Spring-сервіс"
                    pubMgr = component "Керування публікацією" "Перевіряє дані, створює модифікацію й версію з деклараціями, завантажує файли, запускає автоперевірку (UC-09)" "Spring-сервіс"
                    autoCheck = component "Сервіс автоперевірки" "Перевіряє цілісність архіву й декларації нової версії (UC-10)" "Spring-сервіс"
                }

                group "Шар інфраструктури" {
                    steamAdapter = component "Адаптер Steam" "Реалізує порт ІСервісSteam: перевірка входу OpenID і запит GetOwnedGames з тайм-аутом і запобіжником (патерн Adapter, QR-04)" "Spring RestClient, Resilience4j"
                    repos = component "Репозиторії MySQL" "Реалізують ІРепозиторійМодифікацій і репозиторії профілів, користувачів, каталогу, звернень і сповіщень (патерн Repository)" "Spring Data JPA" "Repositories"
                    s3Adapter = component "Адаптер S3" "Реалізує порт ІСховищеФайлів: PutObject і GetObject з повторними спробами (патерн Adapter, QR-08)" "AWS SDK for Java"
                }
            }
            db = container "База даних mod_compatibility" "Користувачі, каталог ігор, модифікації, версії, файли, декларації, профілі, звернення, сповіщення (13 таблиць)" "MySQL 8" "Database"
        }

        // Рівень 1 - системний контекст.
        // Технології на цьому рівні не вказуються (методичні вказівки, розділ 2.3),
        // тому перевірку "зв'язок без технології" для цих зв'язків вимкнено.
        player -> modsys "Прив'язує Steam, формує профілі модифікацій, подає скарги й звіти про конфлікти, переглядає сповіщення" {
            properties {
                "structurizr.inspection.model.relationship.technology" "ignore"
            }
        }
        author -> modsys "Публікує модифікації та нові версії, подає апеляції, переглядає результат модерації" {
            properties {
                "structurizr.inspection.model.relationship.technology" "ignore"
            }
        }
        curator -> modsys "Модерує публікації, розглядає скарги й звіти про конфлікти, присвоює статуси якості" {
            properties {
                "structurizr.inspection.model.relationship.technology" "ignore"
            }
        }
        admin -> modsys "Додає ігри до каталогу, розглядає апеляції, переглядає звіти та статистику" {
            properties {
                "structurizr.inspection.model.relationship.technology" "ignore"
            }
        }
        publisher -> modsys "Позначає модифікації як офіційно несумісні з версією гри" {
            properties {
                "structurizr.inspection.model.relationship.technology" "ignore"
            }
        }
        modsys -> steam "Підтверджує обліковий запис Steam і отримує перелік ігор гравця" {
            properties {
                "structurizr.inspection.model.relationship.technology" "ignore"
            }
        }
        modsys -> s3 "Зберігає файли модифікацій і отримує архіви для перевірки" {
            properties {
                "structurizr.inspection.model.relationship.technology" "ignore"
            }
        }

        // Рівень 2 - контейнери (для кожного зв'язку вказано протокол)
        player -> web "Формує профілі модифікацій, переглядає Load Order і сповіщення" "HTTPS"
        author -> web "Публікує модифікації та нові версії" "HTTPS"
        curator -> web "Модерує публікації, розглядає звернення" "HTTPS"
        admin -> web "Веде каталог ігор, розглядає апеляції" "HTTPS"
        publisher -> web "Позначає модифікації як офіційно несумісні" "HTTPS"
        webserver -> web "Доставляє файли застосунку в браузер" "HTTPS"
        web -> steam "Перенаправляє гравця на вхід через Steam" "OpenID 2.0/HTTPS"
        web -> api "Викликає REST API" "JSON/HTTPS"
        api -> steam "Перевіряє вхід через Steam і отримує перелік ігор гравця" "OpenID 2.0, JSON/HTTPS"
        api -> s3 "Завантажує й отримує архіви та скріншоти" "S3 API/HTTPS"
        api -> db "Читає й записує дані" "SQL/TCP (JDBC)"

        // Рівень 3 - компоненти API-застосунку
        web -> secFilter "Надсилає запити із сесійним токеном" "JSON/HTTPS"
        secFilter -> accountCtl "Передає перевірений запит" "виклик методу"
        secFilter -> modCtl "Передає запит куратора або заявника" "виклик методу"
        secFilter -> adminCtl "Передає запит адміністратора чи видавця" "виклик методу"
        secFilter -> pubCtl "Передає запит автора" "виклик методу"
        accountCtl -> accountSvc "Вхід і прив'язка Steam" "виклик методу"
        accountCtl -> profileMgr "Операції з профілями" "виклик методу"
        modCtl -> modMgr "Передає рішення куратора та звернення" "виклик методу"
        adminCtl -> adminSvc "Передає дії адміністратора й видавця, запит сповіщень" "виклик методу"
        pubCtl -> pubMgr "Передає дані публікації" "виклик методу"
        profileMgr -> accountSvc "Перевіряє ліцензію гри (UC-03)" "виклик методу"
        profileMgr -> compatSvc "Перевіряє сумісність профілю (UC-05)" "виклик методу"
        pubMgr -> autoCheck "Запускає автоперевірку (UC-10)" "виклик методу"
        pubMgr -> adminSvc "Передає результат автоперевірки для сповіщення автора" "подія Spring" "Async"
        modMgr -> adminSvc "Передає результат модерації для сповіщення автора" "подія Spring" "Async"
        accountSvc -> steamAdapter "Перевіряє вхід і отримує перелік ігор гравця" "виклик методу"
        accountSvc -> repos "Читає й зберігає користувачів і верифікації ліцензій" "виклик методу"
        profileMgr -> repos "Читає й зберігає профілі та чинні декларації" "виклик методу"
        modMgr -> repos "Знаходить і зберігає агрегат «Модифікація» та звернення" "виклик методу"
        adminSvc -> repos "Зберігає сповіщення, ігри та позначки несумісності" "виклик методу"
        pubMgr -> repos "Зберігає агрегат «Модифікація»" "виклик методу"
        pubMgr -> s3Adapter "Завантажує архів і скріншоти" "виклик методу"
        autoCheck -> repos "Читає каталог модифікацій і декларації" "виклик методу"
        autoCheck -> s3Adapter "Отримує архів для перевірки" "виклик методу"
        steamAdapter -> steam "Перевіряє вхід і викликає GetOwnedGames" "OpenID 2.0, JSON/HTTPS"
        repos -> db "Читає й записує дані" "SQL/TCP (JDBC)"
        s3Adapter -> s3 "Викликає PutObject і GetObject з повторними спробами" "S3 API/HTTPS"

        // Розгортання - середовище Production (ADR-05)
        prod = deploymentEnvironment "Production" {
            deploymentNode "Пристрій користувача" "" "ПК, веб-браузер" {
                webInst = containerInstance web
            }
            deploymentNode "Хмарний провайдер" "" "IaaS, регіон EU, приватна мережа; брандмауер відкриває ззовні лише порт 443" {
                deploymentNode "Сервер застосунків" "" "Віртуальна машина 2 vCPU / 4 ГБ, Ubuntu Server 24.04 LTS, Docker Engine, Docker Compose" {
                    proxy = infrastructureNode "Зворотний проксі" "Завершує HTTPS (сертифікат Let's Encrypt), передає запити до файлів застосунку веб-серверу, а запити /api - API-застосунку" "Caddy"
                    webserverInst = containerInstance webserver
                    apiInst = containerInstance api
                }
                deploymentNode "Сервер бази даних" "" "Віртуальна машина 2 vCPU / 4 ГБ, Ubuntu Server 24.04 LTS" {
                    deploymentNode "СКБД" "" "MySQL 8 Community Server, щоденне резервне копіювання" {
                        dbInst = containerInstance db
                    }
                }
            }
            deploymentNode "Valve" "" "Інфраструктура Steam" {
                steamInst = softwareSystemInstance steam
            }
            deploymentNode "Постачальник об'єктного сховища" "" "S3-сумісне хмарне сховище" {
                s3Inst = softwareSystemInstance s3
            }

            webInst -> proxy "Завантажує застосунок і надсилає запити /api" "HTTPS, порт 443"
            proxy -> webserverInst "Передає запити до файлів застосунку" "HTTP, порт 80"
            proxy -> apiInst "Передає запити /api" "HTTP, порт 8080"
        }
    }

    views {

        systemContext modsys "Context" "Діаграма системного контексту" {
            title "Діаграма системного контексту (System Context) - Система управління залежностями та забезпечення сумісності ігрових модифікацій"
            include *
            autoLayout tb
        }

        container modsys "Containers" "Діаграма контейнерів" {
            title "Діаграма контейнерів (Container) - Система управління залежностями та забезпечення сумісності ігрових модифікацій"
            include *
            // розташування задано вручну і зберігається у workspace.json
        }

        component api "Components" "Діаграма компонентів контейнера API-застосунок" {
            title "Діаграма компонентів (Component) - контейнер API-застосунок"
            include *
            // зв'язок показано на діаграмі контейнерів
            exclude relationship==web->steam
            // розташування задано вручну і зберігається у workspace.json
        }

        // Динамічна діаграма UC-09 на рівні контейнерів; кроки відповідають
        // повідомленням діаграми послідовностей UC-09 ЛР № 7 (основний потік)
        dynamic modsys "UC09" "Динамічна діаграма UC-09 «Опублікувати модифікацію»" {
            title "Динамічна діаграма (Dynamic) - UC-09 «Опублікувати модифікацію»"
            author -> web "Підтверджує публікацію: дані, декларації, архів і скріншоти"
            web -> api "Надсилає дані публікації на перевірку"
            web -> api "Надсилає публікацію з файлами"
            api -> s3 "Зберігає архів і скріншоти (PutObject, повторні спроби)"
            api -> db "Зберігає модифікацію, версію «на модерації», декларації та відомості про файли"
            api -> db "Читає каталог модифікацій і декларації для автоперевірки (UC-10)"
            api -> s3 "Отримує архів для перевірки цілісності (UC-10)"
            autoLayout lr
        }

        deployment modsys prod "Deployment" "Діаграма розгортання, середовище Production" {
            title "Діаграма розгортання (Deployment) - середовище Production"
            include *
            // запити браузера проходять через зворотний проксі
            exclude relationship==webInst->apiInst
            exclude relationship==webserverInst->webInst
            // розташування задано вручну і зберігається у workspace.json
        }

        // Українські назви типів елементів на діаграмах ([Особа], [Програмна система] ...)
        terminology {
            person "Особа"
            softwareSystem "Програмна система"
            container "Контейнер"
            component "Компонент"
            deploymentNode "Вузол розгортання"
            infrastructureNode "Інфраструктурний вузол"
            relationship "Зв'язок"
        }

        styles {
            // білий текст - лише для блоків із темною заливкою
            element "Person" {
                shape Person
                background #08427b
                color #ffffff
            }
            element "Software System" {
                background #1168bd
                color #ffffff
            }
            element "External" {
                background #8b8b8b
            }
            element "Main" {
                width 700
                height 420
            }
            element "Container" {
                background #438dd5
                color #ffffff
            }
            // межі системи й контейнера, групи шарів і вузли розгортання -
            // темний підпис, щоб його було видно на білому тлі звіту
            element "Boundary" {
                color #444444
                stroke #444444
            }
            element "Group" {
                color #444444
                stroke #444444
            }
            element "Deployment Node" {
                color #444444
                stroke #444444
            }
            element "Browser" {
                shape WebBrowser
            }
            element "Database" {
                shape Cylinder
            }
            element "Component" {
                background #85bbf0
                color #000000
            }
            element "Infrastructure Node" {
                background #e5e5e5
                color #000000
            }
            // широкий блок, до якого звертаються всі сервіси шару застосунку
            element "Repositories" {
                width 2700
            }
            relationship "Relationship" {
                style dashed
            }
            relationship "Async" {
                style dotted
            }
        }
    }
}
