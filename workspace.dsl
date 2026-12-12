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

            // Архітектурні рішення (записи ADR у форматі adr-tools)
            !adrs docs/adrs

            // Рівень 2 - контейнери (стиль: клієнт-сервер + модульний моноліт, ADR-01)
            web = container "Веб-застосунок" "Інтерфейс для всіх п'яти ролей: профілі й Load Order, публікація, черга модерації, звернення, каталог ігор, центр сповіщень" "TypeScript, React (SPA)" "Browser"
            webserver = container "Веб-сервер" "Роздає файли веб-застосунку (HTML, JS, CSS) у браузер користувача" "nginx"
            api = container "API-застосунок" "Модульний моноліт: логіка всіх прецедентів, перевірка сумісності й обчислення Load Order, перевірка ролей, інтеграція зі Steam і S3, сповіщення" "Java 21, Spring Boot"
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
            element "Element" {
                color #ffffff
            }
            element "Person" {
                shape Person
                background #08427b
            }
            element "Software System" {
                background #1168bd
            }
            element "External" {
                background #8b8b8b
            }
            element "Container" {
                background #438dd5
            }
            element "Browser" {
                shape WebBrowser
            }
            element "Database" {
                shape Cylinder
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
